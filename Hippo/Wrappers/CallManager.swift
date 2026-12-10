//
//  CallManager.swift
//  SDKDemo1
//
//  Created by Vishal on 14/11/18.
//

import Foundation

/// Shadows Foundation's NSLog inside this module so logs also show in Release
/// builds' Xcode console (which only shows print output here).
func NSLog(_ format: String, _ args: CVarArg...) {
    print(String(format: format, arguments: args))
}


struct CallData {
    var peerData: User
    var callType: CallType
    var muid: String
    var signallingClient: HippoChannel
    var transactionId: String?
}

struct GroupCallData{
    var peerData: User
    var callType: CallType
    var muid: String
    var signallingClient : GroupCallChannel
    var isMuted : Bool
}

#if canImport(HippoCallClient)
import HippoCallClient
#endif


class CallManager {
    
    static let shared = CallManager()
    
//    func startCall(call: CallData, completion: @escaping (Bool) -> Void) {
//        #if canImport(HippoCallClient)
//        let peerUser = call.peerData
//        guard let peer = HippoUser(name: peerUser.fullName, userID: peerUser.userID, imageURL: peerUser.image) else {
//            return
//        }
//        guard let currentUser = getCurrentUser() else {
//            return
//        }
//
//        let callToMake = Call(peer: peer, signalingClient: call.signallingClient, uID: call.muid, currentUser: currentUser, type: getCallTypeWith(localType: call.callType))
//        HippoCallClient.shared.startCall(call: callToMake, completion: completion)
//        #else
//        completion(false)
//        #endif
//    }
    
    
    
    func startGroupCall(call: GroupCallData, groupCallChannelData : GroupCallChannelData, completion: @escaping (Bool, NSError?) -> Void){
        #if canImport(HippoCallClient)
        let peerUser = call.peerData
        guard let peer = HippoUser(name: peerUser.fullName, userID: peerUser.userID, enUserID: peerUser.enUserID, imageURL: peerUser.image) else {
            return
        }
        guard let currentUser = getCurrentUser() else {
            return
        }
        let callToMake = Call(peer: peer, signalingClient: call.signallingClient, uID: call.muid, currentUser: currentUser, type: getCallTypeWith(localType: call.callType), link: "", isGroupCall: true, jitsiUrl: HippoConfig.shared.jitsiUrl ?? "", transactionId: nil)

        let groupCallData = CallClientGroupCallData(roomTitle: groupCallChannelData.roomTitle ?? "", roomUniqueId: groupCallChannelData.roomUniqueId ?? "", transactionId :groupCallChannelData.transactionId ?? "", userType: currentUserType() == .agent ? "agent" : "customer", isMuted : call.isMuted)

        HippoCallClient.shared.startGroupCall(call: callToMake, groupCallData: groupCallData)
        #else
        completion(false,nil)
        #endif
    }
    
    func joinCallLink(customerName: String, customerImage: String, url: String, isInviteEnabled: Bool,callType:String) {
        HippoCallClient.shared.joinCallLink(customerName: customerName, customerImage: customerImage, url: url, isInviteEnabled: isInviteEnabled, callType: callType)
    }
    
    
    // use this method if you are using jitsi branch for calling feature

    func startCall(call: CallData, completion: @escaping (Bool, NSError?) -> Void) {
        #if canImport(HippoCallClient)
        let peerUser = call.peerData
        guard let peer = HippoUser(name: peerUser.fullName, userID: peerUser.userID, enUserID: peerUser.enUserID, imageURL: peerUser.image) else {
            return
        }
        guard let currentUser = getCurrentUser() else {
            return
        }
        // A tap while another call is ringing, connecting or just ended is ignored.
        // The completion is not called: callers treat a failure as "hang up the current
        // call" (or assert), which would end the call that is still running.
        guard HippoCallClient.shared.canStartNewCall() else {
            NSLog("[HippoCall] STOP: call tap ignored, another call is in progress or just ended")
            return
        }
//        #if canImport(JitsiMeetSDK)
//        let callToMake = Call(peer: peer, signalingClient: call.signallingClient, uID: call.muid, currentUser: currentUser, type: getCallTypeWith(localType: call.callType), link: "", jitsiUrl: HippoConfig.shared.jitsiUrl ?? "", transactionId: call.transactionId)
//        #else
        let callToMake = Call(peer: peer, signalingClient: call.signallingClient, uID: call.muid, currentUser: currentUser, type: getCallTypeWith(localType: call.callType), link: "", jitsiUrl: HippoConfig.shared.jitsiUrl ?? "", transactionId: call.transactionId)
//         #endif
        
        HippoCallClient.shared.startCall(call: callToMake, isInviteEnabled: BussinessProperty.current.isCallInviteEnabled ?? false, completion: completion)
        reportCallOnCallKit(call: call, peer: peer)
//        #else
//        completion(false,nil)
        #endif
    }

    func reportCallOnCallKit(call: CallData, peer: HippoUser){
        let callType: Call.CallType = call.callType == .audio ? .audio : .video
        let request = PresentCallRequest(peer: peer, callType: callType, callUUID: call.muid)
        CallKitManager.shared.startNewOutgoingCall(request: request) { isReportedSuccss in
            print("is call successfully reported to callkit - \(isReportedSuccss)")
        }
    }

    func startWebRTCCall(call: CallData, completion: @escaping (Bool) -> Void) {
//        #if canImport(HippoCallClient)
//        let peerUser = call.peerData
//        guard let peer = HippoUser(name: peerUser.fullName, userID: peerUser.userID, enUserID: peerUser.enUserID, imageURL: peerUser.image) else {
//            return
//        }
//        guard let currentUser = getCurrentUser() else {
//            return
//        }
//        #if canImport(JitsiMeetSDK)
//        let callToMake = Call(peer: peer, signalingClient: call.signallingClient, uID: call.muid, currentUser: currentUser, type: getCallTypeWith(localType: call.callType), link: "", jitsiUrl: HippoConfig.shared.jitsiUrl ?? "", transactionId: nil)
//         #else
//         let callToMake = Call(peer: peer, signalingClient: call.signallingClient, uID: call.muid, currentUser: currentUser, type: getCallTypeWith(localType: call.callType), link: "")
//
//         #endif
//        HippoCallClient.shared.startWebRTCCall(call: callToMake, completion: completion)
//        #else
//        completion(false)
//        #endif
    }
    
    func startConnection(peerUser: User, muid: String, callType: CallType, completion: (Bool) -> Void) {
        #if canImport(HippoCallClient)
        guard let peer = HippoUser(name: peerUser.fullName, userID: peerUser.userID, enUserID: peerUser.enUserID, imageURL: peerUser.image) else {
            return
        }
        let type = getCallTypeWith(localType: callType)
        let request = PresentCallRequest.init(peer: peer, callType: type, callUUID: muid)
        HippoCallClient.shared.startConnecting(call: request, uuid: muid)
        #endif
    }
    
    func hungupCall() {
        #if canImport(HippoCallClient)
        HippoCallClient.shared.hangupCall()
        #endif
    }
    
    #if canImport(HippoCallClient)
    func getCallTypeWith(localType: CallType) -> Call.CallType {
        var type = Call.CallType.audio
        
        switch localType {
        case .audio:
            type = .audio
        case .video:
            type = .video
        }
        return type
    }
    #endif
    
    func isCallClientAvailable() -> Bool {
        #if canImport(HippoCallClient)
        return true
        #else
        return false
        #endif
    }
    
    func initCallClientIfPresent() {
        #if canImport(HippoCallClient)
        setCredentials()
        setCallClientDelegate()
        #endif
    }
    
    private func setCredentials() {
        #if canImport(HippoCallClient)
        HippoCallClient.shared.setCredentials(rawCredentials: testCredentials())
        #endif
    }
    func findActiveCallUUID() -> String? {
        #if canImport(HippoCallClient)
        return HippoCallClient.shared.activeCallUUID
        #else
        return nil
        #endif
    }
    private func setCallClientDelegate() {
        #if canImport(HippoCallClient)
        HippoCallClient.shared.registerHippoCallClient(delegate: self)
        #endif
    }
    
 
    func voipNotificationRecievedForGroupCall(payloadDict: [String: Any]){
        #if canImport(HippoCallClient)
        guard let peer = HippoUser(json: payloadDict) else {
            return
        }
        var channelId : Int?
        
        if let channelID = payloadDict["channel_id"] as? Int{
            channelId = channelID
        }else if let channelID = Int.parse(values: payloadDict, key: "channel_id"){
            channelId = channelID
        }
        guard let channel_id = channelId else {
            return
        }
        
        let groupCallChannel = GroupCallChannel(channel_id)
        restoreCurrentUserForKilledStateCall()
        guard let currentUser = getCurrentUser() else {
            return
        }
        HippoCallClient.shared.voipNotificationRecievedForGroupCall(dictionary: payloadDict, peer: peer, signalingClient: groupCallChannel, currentUser: currentUser, isInviteEnabled: BussinessProperty.current.isCallInviteEnabled ?? false)
        #else
        print("cannot import HippoCallClient")
        #endif
    }
    
    
    func voipNotificationRecieved(payloadDict: [String: Any]) {
        #if canImport(HippoCallClient)
        guard let peer = HippoUser(json: payloadDict), let channelID = Int.parse(values: payloadDict, key: "channel_id") else {
            NSLog("[HippoCall] STOP: push has no usable caller or channel_id")
            return
        }
        let channel = FuguChannelPersistancyManager.shared.getChannelBy(id: channelID)
        
        restoreCurrentUserForKilledStateCall()

        guard let currentUser = getCurrentUser() else {
            NSLog("[HippoCall] STOP: logged-in user could not be restored")
            return
        }
        HippoCallClient.shared.voipNotificationRecieved(dictionary: payloadDict, peer: peer, signalingClient: channel, currentUser: currentUser, isInviteEnabled: BussinessProperty.current.isCallInviteEnabled ?? false)
        #else
        print("cannot import HippoCallClient")
        #endif
    }
    
    func actionFromCallKit(isAnswered: Bool, completion: @escaping (Bool) -> Void){
        #if canImport(HippoCallClient)
        HippoCallClient.shared.actionFromCallKit(isAnswered: isAnswered, completion: completion)
        #else
        print("cannot import HippoCallClient")
        #endif
    }
    
    func passAppSecret(key: String, agentToken: String, userType: UserType){
        #if canImport(HippoCallClient)
        HippoCallClient.shared.appSecretkeyFromCallManager(key: key, agentToken: agentToken, userType: userType == .customer ? .customer : .agent)
        #else
        print("cannot import HippoCallClient")
        #endif
    }
    
    private func testCredentials() -> [String :Any] {
        let ice_servers: [String: Any] = [
            "stun": ["stun:turnserver.fuguchat.com:19305"],
            "turn":  [
                "turn:turnserver.fuguchat.com:19305?transport=UDP",
                "turn:turnserver.fuguchat.com:19305?transport=TCP",
                "turns:turnserver.fuguchat.com:5349?transport=UDP",
                "turns:turnserver.fuguchat.com:5349?transport=TCP"
            ]]
        let json: [String: Any] =  ["credential": "3FXCGBCnDfqsrOqs",
                                    "username": "fuguadmin",
                                    "ice_servers": ice_servers,
                                    "turn_api_key": "VPlwuCJcizZye2znMflmJ75x0IraJ5cQ"]
        return json
    }
    
    #if canImport(HippoCallClient)
    /// A VoIP push can relaunch a killed app without the app's login flow running, so
    /// rebuild the logged-in user from what was persisted at login. Agent first (its
    /// login data is stored; a customer login clears it), then the cached customer.
    /// Without this, the call joins Jitsi as "Visitor" with no photo.
    func restoreCurrentUserForKilledStateCall() {
        if HippoConfig.shared.agentDetail == nil {
            HippoConfig.shared.setAgentStoredData()
        }
        if HippoConfig.shared.agentDetail == nil, HippoConfig.shared.userDetail == nil {
            HippoConfig.shared.userDetail = HippoUserDetail.restoredFromCallIdentityCache()
        }
        // Login normally passes these, but a VoIP relaunch does not run the login flow.
        if HippoConfig.shared.appUserType == .agent {
            HippoConfig.shared.passAppSecretKeyToHippoConfig(agentToken: HippoConfig.shared.agentDetail?.fuguToken ?? "", userType: .agent)
        } else {
            HippoConfig.shared.passAppSecretKeyToHippoConfig(userType: .customer)
        }
    }

    func getCurrentUser() -> HippoUser? {
        switch HippoConfig.shared.appUserType {
        case .customer:
            guard let user = HippoConfig.shared.userDetail else {
                return nil
            }
            let name = user.fullName ?? ""
            let userID = HippoUserDetail.fuguUserID ?? -1
            let userImage = user.userImage
            let enUserID = HippoUserDetail.fuguEnUserID ?? ""
            return HippoUser(name: name, userID: userID, enUserID: enUserID, imageURL: userImage?.absoluteString)
        case .agent:
            guard let agentDetail = HippoConfig.shared.agentDetail else {
                return nil
            }
            return HippoUser(name: agentDetail.fullName, userID: agentDetail.id, enUserID: agentDetail.enUserId, imageURL: agentDetail.userImage)
        }
    }
    #endif
}

#if canImport(HippoCallClient)
extension CallManager: HippoCallClientDelegate {
    func didReceiveCallSignalType(_ type: JitsiCallSignal.JitsiSignalType) {
        HippoConfig.shared.delegate?.didReceiveCallSignalType(type)
    }

    func callStarted(isCallStarted: Bool) {
         HippoConfig.shared.jitsiOngoingCall = isCallStarted
    }

    func loadCallPresenterView(request: CallPresenterRequest) -> CallPresenter? {
        return HippoConfig.shared.notifyCallRequest(request)
    }
    
    func shareUrlApiCall(url : String) {
        let shareUrlHelper = ShareUrlHelper()
        shareUrlHelper.shareUrlApiCall(url: url) { (url) in
            if let view = UIApplication.shared.currentKeyWindow?.subviews.last {
                let text = url
                
                // set up activity view controller
                let textToShare = [ text ]
                let activityViewController = UIActivityViewController(activityItems: textToShare, applicationActivities: nil)
                activityViewController.popoverPresentationController?.sourceView = view // so that iPads won't crash
                
                // exclude some activity types from the list (optional)
                activityViewController.excludedActivityTypes = [ UIActivity.ActivityType.airDrop, UIActivity.ActivityType.postToFacebook ]
                DispatchQueue.main.async {
                    getLastVisibleController()?.present(activityViewController, animated: true, completion: nil)
                }
            }
        }
    }
}
#endif
