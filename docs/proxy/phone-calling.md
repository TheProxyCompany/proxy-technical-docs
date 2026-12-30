# Phone calling

Proxy can answer missed calls to your real cell number and place outbound
calls when you approve a Move. Calls flow through Twilio or Telnyx Media
Streams into the same realtime voice pipeline as Omni, so the conversation
transcript appears in your direct chat and on your Life Map.

## How calls reach Proxy

Set your carrier to forward only missed, busy, or unreachable calls to your
Proxy voice number. Answered calls stay direct on your phone. When a call is
forwarded, the carrier opens a signed Media Streams WebSocket to your Proxy,
which answers with the realtime voice model.

Outbound calls are Move-gated: asking Proxy to call someone creates a pending
Move card naming the recipient, verified caller ID, purpose, and script.
Nothing dials until you resolve that Move.

## Setup

You need a Twilio or Telnyx account with a voice number, your real cell
number verified as a caller ID, and your Proxy address as the public webhook
base. Ask Proxy for the phone setup procedure, or open the phone calling setup
Move. Proxy returns the exact steps and the carrier codes for your phone.

Verified Caller ID always requires you to enter an OTP the carrier sends by
voice or SMS. Proxy does not read or enter the OTP for you.

### Carrier conditional forwarding codes

Dial these on your cell phone. Confirm your carrier supports the code before
relying on it.

GSM / MMI lines (AT&T, T-Mobile, most unlocked iPhone and Android lines):

| Purpose | Code |
| --- | --- |
| Forward missed calls after 20 seconds | `**61*<proxy-number>**20#` |
| Forward when unreachable | `**62*<proxy-number>#` |
| Forward when busy | `**67*<proxy-number>#` |
| Cancel conditional forwarding | `##002#` |

Verizon:

| Purpose | Code |
| --- | --- |
| Forward when busy or unanswered | `*71<proxy-number>` |
| Cancel conditional forwarding | `*73` |

## Turn latency

The live voice bridge targets under 600 ms from your final spoken words to
the first audio Proxy sends back. Each call receipt reports the measured turn
latency and whether it stayed within budget.

## Transcripts

When a call ends, Proxy writes a call receipt into the agent's direct chat
and adds a phone call transcript note to your Life Map, alongside the speech
observations captured during the call.
