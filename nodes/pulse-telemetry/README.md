# nodes/pulse-telemetry

Where the development Pulse collector stores traces and logs (ADR-0040). The collector posts OTLP to a data collection rule, the rule writes to the shared workspace `log-hd-shared-dev`, and Application Insights reads it there.

| Resource | Purpose |
| --- | --- |
| `appi-hd-pulse-dev` | Application Insights over the shared workspace. Sending with its own key is off |
| `dce-hd-pulse-dev` | The address that takes OTLP. Reachable from the internet, refuses every caller without the role below |
| `dcr-hd-pulse-dev` | The rule that routes traces and logs to the workspace |
| One role assignment | `Monitoring Metrics Publisher` on the rule, for the collector's own identity |
| Table retention | 90 days on the four OpenTelemetry tables. The rest of the workspace keeps 30 |
| Backend | Container `tfstate-pulse-dev`, key `dev/pulse-telemetry.tfstate` |

After an apply, copy the two outputs to `HoneyDrunk:AzureMonitor:TracesEndpoint` and `HoneyDrunk:AzureMonitor:LogsEndpoint` in App Configuration, label `honeydrunk-pulse`, and keep `HoneyDrunk:AzureMonitor:ExportMetrics` at `false`. A new grant takes about ten minutes to work.

Metrics are not stored yet. They need an Azure Monitor workspace and senders that use delta temporality.

The rule also declares agent sources for the OpenTelemetry streams. Azure refuses the rule when only the direct sources name Application Insights. They collect nothing unless someone who can change this subscription attaches a machine to the rule.

The workspace has no daily cap, so the collector sends here only what a signed-in sender sent. Read [state and authentication](../../docs/terraform-state.md) before a plan.
