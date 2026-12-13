# The Pod: Backup API Accounts for Generation

A person with a Proxy address has more than one way to run a model: the
Macs they own, an API key at Anthropic, a second one for work, prepaid
credits at OpenRouter or Fireworks. The pod lets generation requests try
those API accounts behind one path at their address:

```text
https://<username>.proxy.ing/inference/pod/v1/...
```

It takes the same bearer as `/inference/v1`. Under `/inference/pod/v1`,
account rotation works for OpenAI `/chat/completions`, `/responses` and
non-streaming `/completions`, and for Anthropic `/messages`. Gemini clients
use `/inference/pod/v1beta/models/{model}:generateContent` or
`:streamGenerateContent`. `/models` lists the existing model catalog; a
listed model may still have no eligible account in this pod.

The `/embeddings` route also exists, but it delegates to the ordinary Orchard
backend. It does not rotate through the pod's API accounts.

## Who Serves a Request

The person keeps a list of accounts in Proxy, under Providers, called
their pod. Each account is one credential for one provider, with a label,
and the list has an order. A request to `/inference/pod/v1` names a model,
and the address works down the list:

1. The first account whose provider serves that model takes the request.
2. If that account has no key, no credit, is rate limited, or the provider
   is unreachable or failing, the next account takes the request.
3. When the model's own provider has no account left, an aggregator
   account that also serves the model, such as OpenRouter, takes it.
4. If the provider adapter returns `400`, the pod does not try another
   account. The Gemini adapter may retry a request on the same account
   when the provider rejects a thinking setting or a thought signature.

Each request starts at the first eligible account again; a refusal does not
move an account down the list or start a cooldown. The order applies within
each provider group: direct-provider accounts come before the declared
aggregator fallback, even if an aggregator appears earlier in the list.

A model the person serves on their own Macs goes straight to those Macs;
no account is involved.

Each refused attempt is recorded as soon as that account refuses, before the
next account is tried. An account
that starts a response is recorded only when it completes, fails or the caller
disconnects. `served` is true only for a completed response; a broken,
incomplete or abandoned response is recorded as failed, with a reason.
The person reads Recent requests on the Your pod card, or a client reads
`/client/v1/pod/ledger`.

Once a response starts, the pod does not try another account. A failed or
abandoned response may still have incurred charges. Each ledger line describes
one account attempt, not each HTTP request the provider adapter sends with
that account. It is not a billing record. A database write failure or process
termination can leave an attempt without a final ledger line.

## What Rotates and What Does Not

The pod rotates API keys and prepaid usage credits: a key at Anthropic,
OpenAI, Google, xAI, Fireworks, Moonshot, OpenRouter or any generation provider in
Proxy's catalog, and the credit balance behind it. Two keys at the same
provider are two accounts in the pod, and the person sets which comes
first.

A consumer subscription the person signs in to, such as Claude Pro or
Max or ChatGPT Plus or Pro, is not an account in the pod. Those
subscriptions are for the vendor's own apps under the vendor's terms, and
the pod does not put a login where an API key goes. When a person wants a
subscription's model behind their address, they add that vendor's API key.

## What a Client Gets

Point an OpenAI client at the pod and read `/models` the way you would at
`/inference/v1`:

```python
from openai import OpenAI

proxy = OpenAI(base_url="https://alice.proxy.ing/inference/pod/v1", api_key=token)
reply = proxy.chat.completions.create(
    model="claude-sonnet-4",
    messages=[{"role": "user", "content": "Summarise my week."}],
)
```

The answer comes from whichever of the person's accounts served it. Your
app does not hold a provider key, does not pick a provider, and does not
find out when the person swaps one account for another.

When no account in the pod serves the model, the address returns `402`.
On the OpenAI-compatible routes, the reason is in `detail`:

```json
{ "detail": "No account in your pod serves 'claude-sonnet-4'. Add one in Proxy under Providers." }
```

Gemini returns the same reason in `error.message`, with `error.code` set
to `402` and `error.status` set to `RESOURCE_EXHAUSTED`.

When every account refuses, the error lists each account's reason. Before
streaming headers are sent, the HTTP status is the last refusal's status.
If headers have already been sent, the error arrives in the stream instead.

## Managing the Pod

Proxy manages the pod on the Mac. A client the person let in can manage
it through the client API:

| Route | Purpose |
| --- | --- |
| `GET /client/v1/pod/accounts` | The pod, first to last |
| `POST /client/v1/pod/accounts` | Add an account: `provider`, `label`, `credential_key` |
| `PUT /client/v1/pod/accounts/order` | Set the order: `ids`, first to last |
| `DELETE /client/v1/pod/accounts/:id` | Take an account out |
| `GET /client/v1/pod/ledger` | The newest ledger lines first, `limit` up to 1000 |

The `credential_key` names an entry in the person's keychain. The secret
itself never passes through the address; Proxy puts it in the keychain on
the Mac.

Accounts, their order and the ledger belong to the Mac serving the request.
This feature does not sync those account records or ledger entries across Macs.
A key pasted into Your pod stays in that Mac's Keychain, including in a
release build. Reusing a key from a provider's card leaves its existing
sync setting unchanged. A synced key alone does not configure another
Mac's pod. Adding an account through the client API records a credential
name; it does not upload the corresponding secret.

Removing an account changes that Mac's pod. Automatic cleanup removes only
unused local credentials; iCloud-synchronized keys are retained because another
Mac may still use them. Removing a pod account does not automatically delete
its synchronized credential.
