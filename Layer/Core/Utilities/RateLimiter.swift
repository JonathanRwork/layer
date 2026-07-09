import Foundation

class RateLimiter {
    static let shared = RateLimiter()
    
    private var timestamps: [String: [Date]] = [:]
    private let writeQueue = DispatchQueue(label: "com.layer.ratelimiter.write")
    
    private init() {}
    
    /// Checks if the requested action is allowed based on simple request window limits.
    func isAllowed(action: String, maxRequests: Int, perSeconds: TimeInterval) -> Bool {
        writeQueue.sync {
            let now = Date()
            var actionTimestamps = timestamps[action] ?? []
            
            actionTimestamps = actionTimestamps.filter { now.timeIntervalSince($0) < perSeconds }
            
            if actionTimestamps.count < maxRequests {
                actionTimestamps.append(now)
                timestamps[action] = actionTimestamps
                return true
            } else {
                #if DEBUG
                print("Rate limit exceeded for action: \(action). Limit: \(maxRequests) per \(perSeconds)s.")
                #endif
                return false
            }
        }
    }
}
