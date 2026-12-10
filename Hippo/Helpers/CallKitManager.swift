//
//  CallKitManager.swift
//  Hippo
//
//  Created by soc-admin on 03/01/22.
//

import Foundation
import CallKit
import AVFoundation
import os

#if canImport(HippoCallClient)
import HippoCallClient
#endif

#if canImport(HippoCallClient)
class CallKitManager: NSObject, CXProviderDelegate {
    
    static let shared = CallKitManager()
    
    // MARK: - Properties
    private static var provider: CXProvider = {
        let nameOfApp = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Hippo"
        let configuration = CXProviderConfiguration(localizedName: nameOfApp)
        configuration.maximumCallGroups = 1
        configuration.maximumCallsPerCallGroup = 1
//        configuration.ringtoneSound = "incoming_call.mp3"
        configuration.supportsVideo = true
        let provider = CXProvider(configuration: configuration)
        return provider
    }()
    
    private var provider = CallKitManager.provider
    private var callKitController = CXCallController()
    
    // MARK: - Intializer
    override init() {
        super.init()
        
        provider.setDelegate(self, queue: nil)
        callKitController.callObserver.setDelegate(self, queue: nil) // TEMPORARY [CallKitDiag]
    }
    
    // MARK: - Methods
    func reportIncomingCallWith(
        request: PresentCallRequest,
        completion: @escaping () -> Void
    ) {

        guard let uuid = UUID(uuidString: request.callUuid) else {
            completion()
            return
        }

        let update = CXCallUpdate()
        update.remoteHandle = CXHandle(type: .generic, value: request.peer.name)
        update.localizedCallerName = request.peer.name
        update.hasVideo = request.callType == .video
        update.supportsDTMF = false
        update.supportsHolding = false
        update.supportsGrouping = false
        update.supportsUngrouping = false

        provider.reportNewIncomingCall(with: uuid, update: update) { [weak self] error in
            if let error = error {
                os_log(.error, "❌ CallKit incoming error: %{public}@", error.localizedDescription)
            } else {
                self?.scheduleRingTimeout(for: uuid)
            }
            completion()
        }

        HippoCallClient.shared.updateProviderInJitsi(with: provider)
    }

    
    func startNewOutgoingCall(request: PresentCallRequest, completion: @escaping (Bool) -> Void) {
        if #available(iOS 12.0, *) {
            os_log(.error, "OS_HIPPO>>>", "startNewOutgoingCall")
        }

        NSLog("[CallKitDiag] start outgoing callUuid=%@ valid=%@", request.callUuid, "\(UUID(uuidString: request.callUuid) != nil)")
        let handle = CXHandle(type: .generic, value: request.peer.name)
        let startCallAction = CXStartCallAction(call: UUID(uuidString: request.callUuid) ?? UUID(), handle: handle)
        let transaction = CXTransaction(action: startCallAction)

        callKitController.request(transaction) { [weak self] (error) in
            DispatchQueue.main.async {
                NSLog("[CallKitDiag] start outgoing request done uuid=%@ error=%@", request.callUuid, String(describing: error))
                guard error == nil else {
                    print("Call Kit Error in starting call -> \(error.debugDescription)")
                    completion(false)
                    return
                }
                self?.provider.reportOutgoingCall(with: UUID(uuidString: request.callUuid) ?? UUID(), connectedAt: Date())
                completion(true)
            }
        }
        HippoCallClient.shared.updateProviderInJitsi(with: self.provider)
    }
    
  
    /// How long an incoming call may ring unanswered. Matches how long the caller
    /// keeps re-sending the call (60 s), so a real call is not cut short.
    static let incomingRingTimeout: TimeInterval = 30

    /// Ends the ringing if the call is still unanswered after the timeout, so a call
    /// whose hang-up was lost cannot ring forever.
    private func scheduleRingTimeout(for uuid: UUID) {
        DispatchQueue.main.asyncAfter(deadline: .now() + CallKitManager.incomingRingTimeout) { [weak self] in
            guard let call = self?.callKitController.callObserver.calls.first(where: { $0.uuid == uuid }),
                  !call.hasConnected, !call.hasEnded else {
                return
            }
            HippoCallClient.shared.endUnansweredIncomingCall(callUID: uuid.uuidString)
        }
    }

    /// Tells CallKit a call is over without running the decline flow, which would act
    /// on whatever call is current. Used for pushes of calls that already finished.
    func reportCallEnded(uuid: UUID, reason: CXCallEndedReason) {
        provider.reportCall(with: uuid, endedAt: nil, reason: reason)
    }

    func endCall(uuid: UUID) {
        let endAction = CXEndCallAction(call: uuid)
        let transaction = CXTransaction(action: endAction)

        callKitController.request(transaction) { error in
            if let error = error {
                os_log(.error, "❌ End call failed: %{public}@", error.localizedDescription)
            }
        }
    }



    // MARK: - CXProviderDelegate
    func provider(_ provider: CXProvider, perform action: CXStartCallAction) {
        NSLog("[CallKitDiag] provider perform CXStartCallAction uuid=%@ (not handled before)", action.callUUID.uuidString)
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        NSLog("[CallKitDiag] provider perform CXEndCallAction uuid=%@", action.callUUID.uuidString)
        HippoCallClient.shared.actionFromCallKit(isAnswered: false, completion: { _ in })
        CallKitAudioBridge.shared.callEnded()
        action.fulfill()
    }
    
    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        CallKitAudioBridge.shared.willAnswer()
        HippoCallClient.shared.actionFromCallKit(isAnswered: true, callUUID: action.callUUID.uuidString) { success in
            if success {
                action.fulfill()
                CallKitAudioBridge.shared.answerFulfilled()
            } else {
                action.fail()
                CallKitAudioBridge.shared.answerFailed()
            }
        }
    }
    
    func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
        CallKitAudioBridge.shared.didActivate(audioSession)
    }
    
    func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
        CallKitAudioBridge.shared.didDeactivate(audioSession)
    }
    
    func providerDidReset(_ provider: CXProvider) {
        NSLog("[CallKitDiag] providerDidReset")
        CallKitAudioBridge.shared.reset()
    }
    
    
    // MARK: - Deinitializer
    deinit {
        print("Audio Call presenter deintialized")
    }
}



// TEMPORARY [CallKitDiag]: logs what iOS itself thinks the app's calls are.
extension CallKitManager: CXCallObserverDelegate {
    func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        NSLog("[CallKitDiag] iOS call changed uuid=%@ outgoing=%@ connected=%@ ended=%@ | all=%@",
              call.uuid.uuidString, "\(call.isOutgoing)", "\(call.hasConnected)", "\(call.hasEnded)",
              callObserver.calls.map { "\($0.uuid.uuidString.prefix(8)) out=\($0.isOutgoing) conn=\($0.hasConnected) ended=\($0.hasEnded)" }.joined(separator: ", "))
    }
}

#endif
