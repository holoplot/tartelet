import Foundation

public enum ProcessShellError: LocalizedError {
   case unexpectedTerminationStatus(Int32, String)

   public var errorDescription: String? {
       switch self {
       case let .unexpectedTerminationStatus(terminationStatus, errorOutput):
            if errorOutput.isEmpty {
                "Unexpected termination status: \(terminationStatus)"
            } else {
                "Unexpected termination status: \(terminationStatus). Output: \(errorOutput)"
            }
       }
   }
}
