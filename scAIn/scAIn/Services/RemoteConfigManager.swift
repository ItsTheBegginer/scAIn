// RemoteConfigManager.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Remote Config service for dynamic routing parameters and feature kill-switch

import Foundation
import FirebaseRemoteConfig

public final class RemoteConfigManager: @unchecked Sendable {
    public static let shared = RemoteConfigManager()
    
    private let remoteConfig: RemoteConfig
    
    // Default bundled parameters
    public var cloudModelName: String {
        remoteConfig.configValue(forKey: "cloud_model_name").stringValue ?? "gemini-3.8-flash"
    }
    
    public var maxChunkCount: Int {
        let val = remoteConfig.configValue(forKey: "max_chunk_count").numberValue.intValue
        return val > 0 ? val : 3
    }
    
    public var routingConfidenceThreshold: Double {
        let val = remoteConfig.configValue(forKey: "routing_confidence_threshold").numberValue.doubleValue
        return val > 0 ? val : 0.6
    }
    
    public var isCloudKillSwitchActive: Bool {
        remoteConfig.configValue(forKey: "cloud_kill_switch").boolValue
    }
    
    public init() {
        self.remoteConfig = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        #if DEBUG
        settings.minimumFetchInterval = 0
        #else
        settings.minimumFetchInterval = 3600
        #endif
        self.remoteConfig.configSettings = settings
        
        let defaults: [String: NSObject] = [
            "cloud_model_name": "gemini-3.8-flash" as NSObject,
            "max_chunk_count": 3 as NSObject,
            "routing_confidence_threshold": 0.6 as NSObject,
            "cloud_kill_switch": false as NSObject
        ]
        self.remoteConfig.setDefaults(defaults)
    }
    
    public func fetchLatestConfig() async {
        do {
            let status = try await remoteConfig.fetchAndActivate()
            #if DEBUG
            print("[RemoteConfig] Fetch status: \(status)")
            #endif
        } catch {
            #if DEBUG
            print("[RemoteConfig] Fetch failed with: \(error.localizedDescription)")
            #endif
        }
    }
}
