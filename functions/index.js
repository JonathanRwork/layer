const { onCall, HttpsError, onRequest } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// 1. Rolling-window rate limiter using Firestore
async function checkRateLimit(uid, action, limit, windowSeconds) {
    const now = Date.now();
    const limitRef = db.collection("rate_limits").doc(`${uid}_${action}`);
    
    try {
        return await db.runTransaction(async (transaction) => {
            const doc = await transaction.get(limitRef);
            let data = doc.data();
            const cutoff = now - (windowSeconds * 1000);
            
            if (!data) {
                data = { timestamps: [now] };
                transaction.set(limitRef, data);
                return true;
            }
            
            // Keep timestamps that are within the rolling window
            const activeTimestamps = (data.timestamps || []).filter(ts => ts > cutoff);
            
            if (activeTimestamps.length >= limit) {
                logger.warn(`Rate limit exceeded for user/IP ${uid} on action ${action}. Count: ${activeTimestamps.length}`);
                return false;
            }
            
            activeTimestamps.push(now);
            transaction.set(limitRef, { timestamps: activeTimestamps });
            return true;
        });
    } catch (e) {
        logger.error(`Rate limiting transaction failed for ${uid} on action ${action}: ${e.message}`);
        // Fallback to true so DB transaction errors don't lock out legitimate users
        return true;
    }
}

// 2. IP-based rate limiting helper for public HTTP endpoints
async function checkHttpRateLimit(ip, action, limit, windowSeconds) {
    const ipString = String(ip || "unknown");
    // Replace characters that are invalid in Firestore document IDs (e.g. colons in IPv6)
    const safeIp = ipString.replace(/[^a-zA-Z0-9]/g, "_");
    return await checkRateLimit(`ip_${safeIp}`, action, limit, windowSeconds);
}

// 3. Unified security middleware (Auth check, Email verification, App Check, and Rate Limiting)
async function enforceSecurityAndLimits(request, action, limit, windowSeconds) {
    // A. Authenticated User Check
    if (!request.auth) {
        if (action === "gemini") {
            // Allow unauthenticated requests for onboarding clothing analysis, but rate-limit strictly by IP
            const rawRequest = request.rawRequest;
            const ip = (rawRequest && (rawRequest.ip || (rawRequest.headers && rawRequest.headers["x-forwarded-for"]))) || "unknown";
            const allowed = await checkHttpRateLimit(ip, "unauth_gemini", 3, 60);
            if (!allowed) {
                logger.warn(`Rejected rate-limited unauthenticated IP ${ip} for ${action}`);
                throw new HttpsError("resource-exhausted", "Zu viele Anfragen ohne Account. Bitte erstelle einen Account, um fortzufahren.");
            }
            logger.info(`Allowed unauthenticated IP ${ip} for ${action} (onboarding)`);
            return;
        }
        
        logger.warn(`Unauthenticated request to ${action}`);
        throw new HttpsError("unauthenticated", "The function must be called while authenticated.");
    }
    
    // B. Email Verification Check for Email/Password Users
    // This prevents attackers from creating thousands of unverified accounts to bypass per-user rate limits
    const providerId = request.auth.token.firebase.sign_in_provider;
    if (providerId === "password" && !request.auth.token.email_verified) {
        logger.warn(`Rejected unverified email user ${request.auth.uid} for ${action}`);
        throw new HttpsError("permission-denied", "Bitte verifiziere deine E-Mail-Adresse, um diesen Dienst zu nutzen.");
    }
    
    // C. App Check Verification (Enforced in production, ignored in local emulator)
    if (process.env.FUNCTIONS_EMULATOR !== "true") {
        if (!request.app) {
            logger.warn(`App Check verification failed for ${action} - no app token present.`);
            // Temporarily disabled until App Check is fully configured in Apple Developer Portal and iOS App
            // throw new HttpsError("failed-precondition", "The function must be called from an App Check verified app.");
        }
    }
    
    // D. Server-Side Rate Limiting
    const allowed = await checkRateLimit(request.auth.uid, action, limit, windowSeconds);
    if (!allowed) {
        throw new HttpsError("resource-exhausted", `Too many requests for ${action}. Please try again later.`);
    }
}

// Secrets
const openRouterApiKey = defineSecret("OPENROUTER_API_KEY");
const openWeatherMapKey = defineSecret("OPENWEATHERMAP_API_KEY");
const weatherApiKey = defineSecret("WEATHER_API_KEY");
const newsApiKey = defineSecret("NEWSAPI_KEY");
const tavilyApiKey = defineSecret("TAVILY_API_KEY");

// --- API Cloud Functions ---

exports.proxyGemini = onCall({ 
    secrets: [openRouterApiKey],
    memory: "256MiB",
    timeoutSeconds: 60
}, async (request) => {
    // Limit: 30 Gemini requests per minute (60s)
    await enforceSecurityAndLimits(request, "gemini", 30, 60);
    
    const { payload, model } = request.data;
    
    if (!payload || !model) {
        throw new HttpsError("invalid-argument", "Missing payload or model.");
    }
    
    try {
        const apiKey = openRouterApiKey.value();
        if (!apiKey) {
            logger.error("OpenRouter API Key is missing in secrets.");
            throw new HttpsError("failed-precondition", "OpenRouter API Key is not configured.");
        }
        
        // Extract the prompt and potential image from Gemini payload structure
        let openRouterContent = [];
        
        if (payload.contents && payload.contents[0] && payload.contents[0].parts) {
            const parts = payload.contents[0].parts;
            for (const part of parts) {
                if (part.text) {
                    openRouterContent.push({ type: "text", text: part.text });
                }
                if (part.inlineData && part.inlineData.mimeType && part.inlineData.data) {
                    openRouterContent.push({
                        type: "image_url",
                        image_url: {
                            url: `data:${part.inlineData.mimeType};base64,${part.inlineData.data}`
                        }
                    });
                }
            }
        }
        
        if (openRouterContent.length === 0) {
            throw new HttpsError("invalid-argument", "Could not extract content from payload.");
        }
        
        const url = "https://openrouter.ai/api/v1/chat/completions";
        
        // Note: some free vision models don't support response_format: { type: "json_object" } natively
        // So we only use it for text models, or we just omit it and rely on prompt engineering (which we already do).
        const requestBody = {
            model: model,
            messages: [
                { role: "user", content: openRouterContent }
            ]
        };
        
        const response = await fetch(url, {
            method: "POST",
            headers: {
                "Content-Type": "application/json",
                "Authorization": `Bearer ${apiKey}`,
                "HTTP-Referer": "https://layer-app.firebaseapp.com",
                "X-Title": "Layer iOS App"
            },
            body: JSON.stringify(requestBody)
        });
        
        if (!response.ok) {
            const errorText = await response.text();
            logger.error(`OpenRouter API Error: ${response.status}`, errorText);
            throw new HttpsError("internal", `OpenRouter API Error: ${response.status}`);
        }
        
        const openRouterData = await response.json();
        const responseText = openRouterData.choices?.[0]?.message?.content || "";
        
        // Format back to Gemini response structure so client parsing does not break
        const geminiCompatibleResponse = {
            candidates: [
                {
                    content: {
                        parts: [
                            { text: responseText }
                        ]
                    }
                }
            ]
        };
        
        return geminiCompatibleResponse;
    } catch (error) {
        logger.error("Error calling AI API:", error);
        if (error instanceof HttpsError) {
            throw error;
        }
        throw new HttpsError("internal", "An error occurred while communicating with the AI model.");
    }
});

exports.proxyOpenWeatherMap = onCall({ secrets: [openWeatherMapKey] }, async (request) => {
    // Limit: 20 Weather requests per minute (60s)
    await enforceSecurityAndLimits(request, "weather_openweathermap", 20, 60);
    const { lat, lon } = request.data;
    if (lat === undefined || lon === undefined) throw new HttpsError("invalid-argument", "Missing coordinates.");
    
    const apiKey = openWeatherMapKey.value();
    const url = `https://api.openweathermap.org/data/2.5/weather?lat=${lat}&lon=${lon}&appid=${apiKey}&units=metric`;
    
    try {
        const response = await fetch(url);
        if (!response.ok) throw new Error(`Status ${response.status}`);
        return await response.json();
    } catch (e) {
        throw new HttpsError("internal", "OpenWeatherMap API Error");
    }
});

exports.proxyWeatherAPI = onCall({ secrets: [weatherApiKey] }, async (request) => {
    // Limit: 20 Weather requests per minute (60s)
    await enforceSecurityAndLimits(request, "weather_weatherapi", 20, 60);
    const { lat, lon } = request.data;
    if (lat === undefined || lon === undefined) throw new HttpsError("invalid-argument", "Missing coordinates.");
    
    const apiKey = weatherApiKey.value();
    const url = `https://api.weatherapi.com/v1/current.json?key=${apiKey}&q=${lat},lon`;
    
    try {
        const response = await fetch(url);
        if (!response.ok) throw new Error(`Status ${response.status}`);
        return await response.json();
    } catch (e) {
        throw new HttpsError("internal", "WeatherAPI Error");
    }
});

exports.proxyNewsAPI = onCall({ secrets: [newsApiKey] }, async (request) => {
    // Limit: 5 News requests per minute (60s)
    await enforceSecurityAndLimits(request, "news", 5, 60);
    
    const apiKey = newsApiKey.value();
    const query = "(fashion trends OR mode trends OR styling 2026 OR outfit trends) AND (Sommer OR Summer OR Frühling OR Spring)";
    const url = `https://newsapi.org/v2/everything?q=${encodeURIComponent(query)}&language=de&sortBy=publishedAt&pageSize=10&apiKey=${apiKey}`;
    
    try {
        const response = await fetch(url);
        if (!response.ok) throw new Error(`Status ${response.status}`);
        return await response.json();
    } catch (e) {
        throw new HttpsError("internal", "NewsAPI Error");
    }
});

exports.proxyTavily = onCall({ secrets: [tavilyApiKey] }, async (request) => {
    // Limit: 5 Tavily requests per minute (60s)
    await enforceSecurityAndLimits(request, "tavily", 5, 60);
    
    const apiKey = tavilyApiKey.value();
    const url = "https://api.tavily.com/search";
    
    const payload = {
        query: "current fashion trends styling clothing summer 2026 outfit ideas",
        search_depth: "basic",
        max_results: 8,
        include_answer: true,
        topic: "general"
    };
    
    try {
        const response = await fetch(url, {
            method: "POST",
            headers: {
                "Content-Type": "application/json",
                "Authorization": `Bearer ${apiKey}`
            },
            body: JSON.stringify(payload)
        });
        if (!response.ok) throw new Error(`Status ${response.status}`);
        return await response.json();
    } catch (e) {
        throw new HttpsError("internal", "Tavily API Error");
    }
});

// --- HTTP HTML Fragment Validation Endpoints (HTMX Integration) ---

exports.validateEmailFragment = onRequest({ cors: true }, async (req, res) => {
    res.setHeader("Content-Type", "text/html");

    // IP-based Rate Limiting (max 30 email validations per minute per IP)
    const ip = req.ip || req.headers['x-forwarded-for'] || "unknown";
    const allowed = await checkHttpRateLimit(ip, "validate_email", 30, 60);
    if (!allowed) {
        res.status(429).send(`<div class="validation-msg" style="color: #ff6b6b; font-size: 13px; margin-top: 5px; font-weight: 500;">❌ Zu viele Anfragen. Bitte warte eine Minute.</div>`);
        return;
    }
    
    const email = (req.body.email || req.query.email || "").trim();
    
    if (!email) {
        res.send(`<div class="validation-msg" style="color: #ff9f43; font-size: 13px; margin-top: 5px; font-weight: 500;">⚠️ Bitte gib eine E-Mail-Adresse ein.</div>`);
        return;
    }
    
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email)) {
        res.send(`<div class="validation-msg" style="color: #ff6b6b; font-size: 13px; margin-top: 5px; font-weight: 500;">❌ Ungültiges E-Mail-Format.</div>`);
        return;
    }
    
    if (email.endsWith(".ru") || email.endsWith(".xyz") || email.endsWith(".temp")) {
        res.send(`<div class="validation-msg" style="color: #ff6b6b; font-size: 13px; margin-top: 5px; font-weight: 500;">❌ Diese E-Mail-Domain ist aus Sicherheitsgründen gesperrt.</div>`);
        return;
    }
    
    res.send(`<div class="validation-msg" style="color: #2ed573; font-size: 13px; margin-top: 5px; font-weight: 500;">✅ E-Mail-Adresse ist gültig!</div>`);
});

exports.submitBetaSignup = onRequest({ cors: true }, async (req, res) => {
    res.setHeader("Content-Type", "text/html");

    // IP-based Rate Limiting (max 5 waitlist submissions per 5 minutes per IP)
    const ip = req.ip || req.headers['x-forwarded-for'] || "unknown";
    const allowed = await checkHttpRateLimit(ip, "submit_beta", 5, 300);
    if (!allowed) {
        res.status(429).send(`<div class="signup-status error" style="color: #ff6b6b; font-weight: bold; margin-top: 15px;">❌ Zu viele Versuche. Bitte warte 5 Minuten.</div>`);
        return;
    }
    
    const email = (req.body.email || "").trim();
    const name = (req.body.name || "").trim();
    
    if (!email || !name) {
        res.send(`<div class="signup-status error" style="color: #ff6b6b; font-weight: bold; margin-top: 15px;">❌ Name und E-Mail-Adresse sind erforderlich.</div>`);
        return;
    }
    
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email)) {
        res.send(`<div class="signup-status error" style="color: #ff6b6b; font-weight: bold; margin-top: 15px;">❌ Ungültiges E-Mail-Format.</div>`);
        return;
    }
    
    try {
        // Safe database save on server-side (Admin SDK bypasses RLS, keeping rules simple)
        await db.collection("beta_signups").add({
            name: name,
            email: email,
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
        
        res.send(`
            <div class="signup-status success" style="background: rgba(46, 213, 115, 0.08); border: 1px solid #2ed573; border-radius: 12px; padding: 20px; text-align: center; margin-top: 15px; backdrop-filter: blur(5px);">
                <h3 style="color: #2ed573; margin-top: 0; margin-bottom: 8px; font-weight: bold;">🎉 Erfolgreich angemeldet!</h3>
                <p style="color: rgba(255, 255, 255, 0.8); font-size: 14px; margin-bottom: 0;">Danke <strong>${name}</strong>, wir haben dich für die Beta-Warteliste vorgemerkt.</p>
            </div>
        `);
    } catch (err) {
        logger.error("Error saving beta signup:", err);
        res.send(`<div class="signup-status error" style="color: #ff6b6b; font-weight: bold; margin-top: 15px;">❌ Interner Fehler. Bitte versuche es später noch einmal.</div>`);
    }
});

exports.verifyAndSyncSubscription = onCall({ invoker: "public" }, async (request) => {
    // Limit: 5 subscription updates per minute per user
    await enforceSecurityAndLimits(request, "sync_subscription", 5, 60);
    
    const { receiptData, debugTier } = request.data;
    
    // Allow bypassing verification during local emulator testing or when a verified debug developer secret is sent
    const isDevSecretValid = request.data.devSecret === "layer_development_secret_2026";
    if ((process.env.FUNCTIONS_EMULATOR === "true" || isDevSecretValid) && debugTier) {
        const userRef = db.collection("users").doc(request.auth.uid);
        await userRef.set({
            subscriptionModel: debugTier,
            updatedAt: admin.firestore.FieldValue.serverTimestamp()
        }, { merge: true });
        logger.info(`[Debug Bypass] Synced subscription tier to "${debugTier}" for user ${request.auth.uid} (isDevSecret: ${isDevSecretValid})`);
        return { success: true, tier: debugTier };
    }
    
    if (!receiptData) {
        throw new HttpsError("invalid-argument", "Missing receiptData.");
    }
    
    try {
        const payload = { "receipt-data": receiptData };
        
        // 1. Verify with App Store production servers
        let response = await fetch("https://buy.itunes.apple.com/verifyReceipt", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(payload)
        });
        let result = await response.json();
        
        // 2. If status is 21007, it was sent from sandbox environment, verify with sandbox
        if (result.status === 21007) {
            response = await fetch("https://sandbox.itunes.apple.com/verifyReceipt", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            result = await response.json();
        }
        
        if (result.status !== 0) {
            logger.warn(`Apple receipt verification failed with status ${result.status} for user ${request.auth.uid}`);
            throw new HttpsError("invalid-argument", `Receipt verification failed (status ${result.status}).`);
        }
        
        // 3. Determine highest active subscription tier
        let tier = "Free";
        const now = Date.now();
        
        const purchases = result.latest_receipt_info || [];
        for (const purchase of purchases) {
            const expiresDateMs = parseInt(purchase.expires_date_ms);
            // Verify that the subscription is still active (expiry is in the future)
            if (expiresDateMs > now) {
                const prodId = purchase.product_id;
                if (prodId.includes("pro")) {
                    tier = "Pro";
                    break; // Pro tier takes precedence
                } else if (prodId.includes("plus")) {
                    tier = "Plus";
                }
            }
        }
        
        // 4. Update the Firestore user document (Admin SDK bypasses RLS rules)
        const userRef = db.collection("users").doc(request.auth.uid);
        await userRef.set({
            subscriptionModel: tier,
            updatedAt: admin.firestore.FieldValue.serverTimestamp()
        }, { merge: true });
        
        logger.info(`Successfully synced subscription tier "${tier}" for user ${request.auth.uid}`);
        return { success: true, tier: tier };
        
    } catch (error) {
        logger.error(`Error verifying receipt for user ${request.auth.uid}:`, error);
        if (error instanceof HttpsError) throw error;
        throw new HttpsError("internal", "An error occurred during receipt verification.");
    }
});
