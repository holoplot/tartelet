import Foundation
import LoggingDomain
import SSHDomain

public struct RunnerDiagnosticsSSHConnectionHandler: VirtualMachineSSHConnectionHandler {
    private let logger: Logger
    private let timeout: Int

    public init(logger: Logger, timeout: Int? = nil) {
        self.logger = logger
        if let timeout {
            self.timeout = timeout
        } else if
            let rawValue = ProcessInfo.processInfo.environment["TARTELET_RUNNER_DIAGNOSTICS_TIMEOUT"],
            let value = Int(rawValue)
        {
            self.timeout = value
        } else {
            self.timeout = 180
        }
    }

    public func didConnect(to virtualMachine: VirtualMachine, through connection: SSHConnection) async throws {
        guard timeout > 0 else {
            return
        }
        logger.info("Read the runner logs of virtual machine named \(virtualMachine.name)")
        try await connection.executeCommand("""
RUNNER_LOG="$HOME/Library/Logs/tartelet/actions-runner.log"
BOOTSTRAP_LOG="$HOME/.tartelet/launchagent-bootstrap.log"
DEADLINE=$(($(date +%s) + \(timeout)))
PRINTED=0
STATUS="unknown"
while [ "$(date +%s)" -lt "$DEADLINE" ]; do
  if [ -f "$RUNNER_LOG" ]; then
    TOTAL=$(wc -l < "$RUNNER_LOG" | tr -d ' ')
    if [ "$TOTAL" -gt "$PRINTED" ]; then
      sed -n "$((PRINTED + 1)),${TOTAL}p" "$RUNNER_LOG"
      PRINTED=$TOTAL
    fi
    if grep -q "Listening for Jobs" "$RUNNER_LOG"; then
      STATUS="listening"
      break
    fi
    if grep -q "start-runner.sh exiting with status" "$RUNNER_LOG"; then
      STATUS="exited"
      break
    fi
  fi
  sleep 2
done
echo "--- runner status: $STATUS ---"
echo "--- launch agent bootstrap log ---"
cat "$BOOTSTRAP_LOG" 2>/dev/null || echo "no bootstrap log"
echo "--- processes ---"
ps -Ao pid,etime,command | grep -E "[s]tart-runner.sh|[R]unner.Listener|[c]onfig.sh" || echo "no runner processes"
echo "--- network ---"
curl -Is -m 10 https://github.com | head -n 1 || echo "github unreachable"
echo "--- disk ---"
df -h / | tail -n 1
echo "--- end of runner diagnostics ---"
""")
    }
}
