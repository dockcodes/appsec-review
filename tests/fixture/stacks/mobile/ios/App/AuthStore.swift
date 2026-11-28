import LocalAuthentication

final class AuthStore {
    func save(token: String) {
        UserDefaults.standard.set(token, forKey: "authToken")
        UserDefaults.standard.set(true, forKey: "onboardingDone")
    }

    func unlock(completion: @escaping (Bool) -> Void) {
        let context = LAContext()
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock") { ok, _ in completion(ok) }
    }

    func debug(token: String) {
        print("refresh token: \(token)")
        print("screen loaded")
    }
}
