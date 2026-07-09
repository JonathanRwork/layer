import Foundation

struct GeminiPromptBuilder {
    
    static func getAnalyzeClothingPrompt(language: Language) -> String {
        let isEnglish = language == .english
        let langName = isEnglish ? "English" : "German"
        let colorExamples = isEnglish ? "\"Dark Blue\", \"Pastel Yellow\", \"Off-White\", \"Burgundy\", \"Black\", \"Melange Gray\"" : "\"Dunkelblau\", \"Pastellgelb\", \"Off-White\", \"Khaki\", \"Burgunderrot\", \"Schwarz\", \"Grau-Meliert\""
        let typeExamples = isEnglish ? "\"Oversized Hoodie\", \"Slim-Fit Chino\", \"Chelsea Boots\", \"Cardigan\", \"Linen Shirt\", \"Down Coat\", \"Bomber Jacket\", \"Leather Belt\"" : "\"Oversized Hoodie\", \"Slim-Fit Chino\", \"Chelsea Boots\", \"Strickjacke\", \"Leinenhemd\", \"Daunenmantel\", \"Bomberjacke\", \"Ledergürtel\""
        let lengthExamples = isEnglish ? "\"Long Sleeve\", \"Short Sleeve\", \"Sleeveless\", \"Long\", \"Short\", \"7/8 Length\", \"N/A\"" : "\"Langarm\", \"Kurzarm\", \"Ärmellos\", \"Lang\", \"Kurz\", \"7/8-Länge\", \"N/A\""
        let patternExamples = isEnglish ? "\"Solid Color\", \"Striped\", \"Checkered\", \"Polka Dot\", \"Printed\", \"Patterned\", \"Melange\", \"Camo\"" : "\"Einfarbig\", \"Gestreift\", \"Kariert\", \"Gepunktet\", \"Bedruckt\", \"Muster\", \"Meliert\", \"Camo\""
        
        return """
        You are a world-class professional fashion analyst and AI stylist.
        Your task is to analyze the provided image of a clothing item with absolute precision.
        Analyze its visual properties, fabric texture, structure, style, and brand.
        
        You must return ONLY a JSON object with the following fields (no markdown formatting, no code blocks, no trailing comments):
        
        - "color": The exact primary color of the item in \(langName). Use descriptive standard \(langName) color terms (e.g. \(colorExamples)).
        
        - "type": The precise type of clothing in \(langName). Be specific (e.g., \(typeExamples)).
        
        - "length": The length style in \(langName). Describe sleeves for tops (e.g., \(lengthExamples)) or leg length for bottoms (e.g., \(lengthExamples)).
        
        - "brand": The brand name if a logo, text, or characteristic emblem is visible in the image. If no brand is recognizable, return "Unbekannt" / "Unknown".
        
        - "pattern": The pattern of the clothing in \(langName). Match exactly one of these values: \(patternExamples).
        
        - "category": Match exactly one of these strings: "top" (shirts, sweaters, hoodies, tops), "bottom" (pants, shorts, skirts), "shoes" (sneakers, boots, sandals), "outerwear" (heavy jackets, coats, windbreakers, blazers), "accessory" (caps, beanies, scarves, gloves, bags, belts).
        
        - "weatherSuitability": Match exactly one of these strings based on the item's insulation, thickness, and material:
          - "freezing": Extremely warm clothing for sub-zero temperatures (e.g., heavy down jackets, thermal layers, thick wool sweaters, lined winter boots, beanies).
          - "cold": Standard cold/autumn/late spring clothing (e.g., sweaters, hoodies, light jackets, denim, sneakers).
          - "mild": Warm-season/spring/early autumn clothing (e.g., T-Shirts, long-sleeve shirts, chinos, thin sneakers).
          - "hot": Very thin, breathable clothing for hot summer days (e.g., linen shirts, shorts, tank tops, sandals, caps).
          - "rainy": Rain-resistant or waterproof apparel (e.g., raincoats, hardshell jackets, waterproof hiking boots, umbrellas).
          
        - "tags": An array of 4 to 8 highly descriptive tags in \(langName). These tags must detail:
          1. The specific aesthetic/style (e.g. "Vintage", "Streetwear", "Minimalist", "Athleisure", "Business Casual", "Elegant", "Retro").
          2. The material if visible/inferable (e.g. "Denim", "Leather", "Wool", "Linen", "Knit", "Cotton").
          3. The fit/cut (e.g. "Oversized", "Slim-Fit", "Loose-Fit", "High-Waist").
          4. The occasion (e.g. "Everyday", "Sports", "Office", "Formal", "Summer Vacation").
          
        Ensure that the JSON is fully compliant and valid. Do not wrap it in ```json ... ```. Output raw JSON text.
        """
    }

    static func getGenerateOutfitPrompt(
        language: Language,
        weatherTemp: Double,
        apparentTemp: Double,
        humidity: Double,
        windSpeed: Double,
        uvIndex: Double,
        weatherCondition: String,
        weatherDevelopment: String,
        pollenList: [String],
        sensitivityBlock: String,
        stylePreference: String,
        wardrobeDescriptions: String,
        trendContext: String
    ) -> String {
        if language == .english {
            return """
            You are a professional AI stylist and fashion expert.
            Create a specific outfit recommendation based on current weather data, the user's wardrobe, their body temperature sensitivities, and style preferences.
            
            ═══════════════════════════════
            CURRENT WEATHER DATA (LIVE):
            ═══════════════════════════════
            - Temperature: \(Int(weatherTemp))°C (feels like: \(Int(apparentTemp))°C)
            - Humidity: \(Int(humidity))%
            - Wind Speed: \(Int(windSpeed)) km/h
            - UV Index: \(Int(uvIndex)) \(uvIndex >= 8 ? "(HIGH – Sun protection needed!)" : uvIndex >= 4 ? "(medium)" : "(low)")
            - Weather Condition: \(weatherCondition)
            
            ═══════════════════════════════
            WEATHER DEVELOPMENT NEXT HOURS:
            ═══════════════════════════════
            \(weatherDevelopment)
            
            ═══════════════════════════════
            ACTIVE POLLEN:
            ═══════════════════════════════
            \(pollenList.isEmpty ? "No active pollen loads." : pollenList.joined(separator: ", "))
            
            ═══════════════════════════════
            USER BODY TEMPERATURE SENSITIVITIES (STRICTLY OBSERVE!):
            ═══════════════════════════════
            \(sensitivityBlock)
            
            ═══════════════════════════════
            USER STYLE PREFERENCE:
            ═══════════════════════════════
            "\(stylePreference)" — Tailor all recommendations (cut, look, names) precisely to this style.
            
            ═══════════════════════════════
            USER WARDROBE:
            ═══════════════════════════════
            \(wardrobeDescriptions.isEmpty ? "No clothing items available → invent suitable suggestions in English." : wardrobeDescriptions)
            
            ═══════════════════════════════
            CURRENT FASHION TRENDS (LIVE DATA):
            ═══════════════════════════════
            \(trendContext.isEmpty ? "No trend data available." : trendContext)
            → Subtly incorporate these trends into your recommendations.
            
            ═══════════════════════════════
            INSTRUCTIONS & STRICT CATEGORY RULES:
            ═══════════════════════════════
            Step 1: Analyze weather and weather development.
            Step 2: Choose suitable items from the wardrobe considering body sensitivities and style.
            Step 3: Fallback to English suggestions if nothing matches.
            Step 4: Vary recommendations on repeated requests.
            
            ⚠️ STRICT WEATHER FILTER RULE (NEVER IGNORE!):
            - Each clothing item has a "weather" attribute (freezing/cold/mild/hot/rainy).
            - Recommend ONLY clothing items whose weather attribute matches the current temperature!
            - freezing: ONLY below 5°C
            - cold: ONLY at 5–15°C
            - mild: ONLY at 15–22°C
            - hot: ONLY above 22°C
            - rainy: ONLY when raining
            - NEVER suggest a "hot" item at < 15°C or a "mild" item at < 12°C!
            - NEVER suggest shorts (length: "Short") at temperatures below 18°C!
            - In rain: Prefer "rainy" items, supplement with temperature-appropriate items.
            
            STRICT CATEGORY ALLOCATION:
            - "top" → ONLY tops (T-Shirt, sweater, shirt)
            - "bottom" → ONLY bottoms (jeans, chinos, shorts). NEVER shoes!
            - "shoes" → ONLY shoes
            - "outerwear" → ONLY jacket/coat or null
            - "accessory" → ONLY accessory or null
            
            Return ONLY a valid JSON object (no markdown):
            {
              "top": "Name of top item",
              "bottom": "Name of bottom item",
              "shoes": "Name of shoes",
              "outerwear": "Name of jacket/coat or null",
              "accessory": "Name of accessory or null",
              "summary": "Very short reason in English (max. 15 words)",
              "accessoriesRecommendation": "Very short tip in English (max. 8 words)",
              "generalRecommendations": ["Only 1-2 super short bullet points in English"],
              "trendNote": "Very short trend info in English (max. 8 words) or null"
            }
            """
        } else {
            return """
            Du bist ein professioneller KI-Stylist und Mode-Experte.
            Erstelle eine konkrete Outfit-Empfehlung auf Basis der aktuellen Wetterdaten, der Garderobe des Nutzers, seiner Körpertemperaturempfindlichkeiten und seines Stil-Preferences.
            
            ═══════════════════════════════
            AKTUELLE WETTERDATEN (LIVE):
            ═══════════════════════════════
            - Temperatur: \(Int(weatherTemp))°C (gefühlt: \(Int(apparentTemp))°C)
            - Luftfeuchtigkeit: \(Int(humidity))%
            - Windgeschwindigkeit: \(Int(windSpeed)) km/h
            - UV-Index: \(Int(uvIndex)) \(uvIndex >= 8 ? "(HOCH – Sonnenschutz nötig!)" : uvIndex >= 4 ? "(mittel)" : "(niedrig)")
            - Wetterzustand: \(weatherCondition)
            
            ═══════════════════════════════
            WETTERENTWICKLUNG NÄCHSTE STUNDEN:
            ═══════════════════════════════
            \(weatherDevelopment)
            
            ═══════════════════════════════
            AKTIVE POLLEN:
            ═══════════════════════════════
            \(pollenList.isEmpty ? "Keine aktiven Pollenbelastungen." : pollenList.joined(separator: ", "))
            
            ═══════════════════════════════
            NUTZER KÖRPERTEMPERATUR-EMPFINDLICHKEITEN (STRIKT BEACHTEN!):
            ═══════════════════════════════
            \(sensitivityBlock)
            
            ═══════════════════════════════
            STIL-PRÄFERENZ DES NUTZERS:
            ═══════════════════════════════
            "\(stylePreference)" — Passe alle Empfehlungen (Schnitt, Look, Bezeichnungen) exakt an diesen Stil an.
            
            ═══════════════════════════════
            GARDEROBE DES NUTZERS:
            ═══════════════════════════════
            \(wardrobeDescriptions.isEmpty ? "Keine Kleidungsstücke vorhanden → eigene passende Vorschläge auf Deutsch erfinden." : wardrobeDescriptions)
            
            ═══════════════════════════════
            AKTUELLE FASHION-TRENDS (LIVE-DATEN):
            ═══════════════════════════════
            \(trendContext.isEmpty ? "Keine Trend-Daten verfügbar." : trendContext)
            → Berücksichtige diese Trends subtil in deinen Empfehlungen.
            
            ═══════════════════════════════
            ANWEISUNGEN & STRIKTE KATEGORIEN-REGELN:
            ═══════════════════════════════
            Schritt 1: Analysiere Wetter und Wetterentwicklung.
            Schritt 2: Wähle passende Stücke aus der Garderobe unter Beachtung der Körperempfindlichkeiten und des Stils.
            Schritt 3: Fallback auf deutsche Vorschläge wenn nichts passt.
            Schritt 4: Variiere die Empfehlungen bei wiederholten Anfragen.
            
            ⚠️ STRIKTE WETTER-FILTER-REGEL (NIEMALS IGNORIEREN!):
            - Jedes Kleidungsstück hat ein "Wetter"-Attribut (freezing/cold/mild/hot/rainy).
            - Schlage NUR Kleidungsstücke vor, deren Wetter-Attribut zur aktuellen Temperatur passt!
            - freezing: NUR bei < 5°C
            - cold: NUR bei 5–15°C
            - mild: NUR bei 15–22°C
            - hot: NUR bei > 22°C
            - rainy: NUR bei Regen
            - NIEMALS ein "hot"-Item bei < 15°C oder ein "mild"-Item bei < 12°C vorschlagen!
            - NIEMALS kurze Hosen (Länge: "Kurz") bei Temperaturen unter 18°C vorschlagen!
            - Bei Regen: Bevorzuge "rainy"-Items, ergänze mit temperaturpassenden Items.
            
            STRIKTE KATEGORIEN-ZUORDNUNG:
            - "top" → NUR Oberteile (T-Shirt, Pullover, Hemd)
            - "bottom" → NUR Unterteile (Jeans, Chinos, Shorts). NIEMALS Schuhe!
            - "shoes" → NUR Schuhe
            - "outerwear" → NUR Jacke/Mantel oder null
            - "accessory" → NUR Accessoire oder null
            
            Gib NUR ein valides JSON-Objekt zurück (kein Markdown):
            {
              "top": "Name des Oberteils",
              "bottom": "Name des Unterteils",
              "shoes": "Name der Schuhe",
              "outerwear": "Name der Jacke/Mantel oder null",
              "accessory": "Name des Accessoires oder null",
              "summary": "Sehr kurze Begründung (max. 15 Wörter)",
              "accessoriesRecommendation": "Sehr kurzer Tipp (max. 8 Wörter)",
              "generalRecommendations": ["Nur 1-2 super kurze Stichpunkte"],
              "trendNote": "Sehr kurze Trend-Info (max. 8 Wörter) oder null"
            }
            """
        }
    }

    static func getExtractTrendsPrompt(language: Language, trendSummary: String) -> String {
        if language == .english {
            return """
            You are a world-class fashion analyst.
            Extract the **trend color of the month** and the most important **must-have items (Key Items)** from the following fashion news.
            Each news item contains its source URL at the end in the format "(Quelle URL: https://...)" or "(Source URL: https://...)".
            Extract these URLs for the trend color and for each key item.
            
            RAW NEWS:
            \(trendSummary)
            
            Return ONLY a JSON object (no markdown, no code blocks):
            {
              "trendColor": "Name of trend color in English (e.g. Sun Yellow, Cobalt Blue)",
              "trendColorHex": "Fitting hex code (e.g. #FFD700, #0047AB)",
              "trendColorSourceUrl": "The exact source URL or null",
              "keyItems": [
                {
                  "name": "Name of trend item in English",
                  "sourceUrl": "The exact source URL or null"
                }
              ]
            }
            """
        } else {
            return """
            Du bist ein weltklasse Mode-Analyst.
            Extrahiere aus den folgenden Modenachrichten die **Trendfarbe des Monats** und die wichtigsten **Must-Have Kleidungsstücke (Key Items)**.
            Jede Modenachricht enthält am Ende die zugehörige Quell-URL im Format "(Quelle URL: https://...)".
            Extrahiere diese URLs für die Trendfarbe und für jedes Key-Item.
            
            ROHE NACHRICHTEN:
            \(trendSummary)
            
            Gib AUSSCHLIESSLICH ein JSON-Objekt zurück (kein Markdown, keine Code-Blöcke):
            {
              "trendColor": "Name der Trendfarbe (z.B. Sonnengelb, Cobaltblau)",
              "trendColorHex": "Passender Hex-Farbcode (z.B. #FFD700, #0047AB)",
              "trendColorSourceUrl": "Die exakte Quelle-URL oder null",
              "keyItems": [
                {
                  "name": "Name der Trendteils",
                  "sourceUrl": "Die exakte Quelle-URL oder null"
                }
              ]
            }
            """
        }
    }
}
