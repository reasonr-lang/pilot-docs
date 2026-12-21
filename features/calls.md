# The call center

**Where:** `src/contexts/Telephony/`: the `Call` machine, the agents' desks, the queues, and the PBX as the external system `Pbx`.

A call comes to one of the company's lines. The IVR knows the caller by the phone: a rider with a ride hears its menu and may cancel a ride with no driver by pressing keys; anyone else waits in the queue, hears their place every thirty seconds, and rings at a free agent, whose softphone in the browser answers. The PBX is FreeSWITCH; the model drives it, and the integration service translates.

## The call as a machine

[`call.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Telephony/model/call.rr#L95-L112):

```rr from=pilot-model:src/contexts/Telephony/model/call.rr#L95
machine(status, [
  incoming: [queued, ended],
  riderMenu: [confirmCancel, queued, ended],
  confirmCancel: [ending, queued, ended],
  calling: [riderMenu, queued, ended],
  queued: [offered, ended],
  offered: [withAgent, queued, ended],
  withAgent: [queued, ended],
  ending: [ended],
], start: [incoming, riderMenu, calling, withAgent])
group(menus, [riderMenu, confirmCancel])
group(live, [incoming, riderMenu, confirmCancel, calling, queued, offered, withAgent, ending])
timeout(incoming, after: 30s, run: unanswered())
timeout(riderMenu, after: 16s, run: toQueue())
timeout(confirmCancel, after: 30s, run: toQueue())
timeout(calling, after: 30s, run: unanswered())
timeout(queued, every: 30s, run: remind())
timeout(ending, after: 2s, run: finish())
```

- **`start:`** names the states a call may begin in: an incoming call, a rider's menu, an outgoing one, or straight with an agent for a call the apps place.
- **Groups** (`menus`, `live`) let one timeout or guard speak of several states.
- **Every wait has its timeout:** an unanswered call ends after 30 seconds, a menu nobody answers goes to the queue after 16, a queued caller is reminded every 30.

## The PBX as an external system

[`pbx.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Telephony/model/pbx.rr#L11-L19):

```rr from=pilot-model:src/contexts/Telephony/model/pbx.rr#L11
external(pbx) Pbx
  ## Answer a parked channel
  request answer(channelId Channel.Id)
  ## Speak the prompts on a channel, then hold music when music is true
  request play(channelId Channel.Id, prompts list<string>, music bool)
  ## Stop what plays on a channel
  request stopPlaying(channelId Channel.Id)
  ## Hang a channel up
  request hangup(channelId Channel.Id)
```

The PBX parks a call to a line and reports each channel's events as commands of the role `pbx` (`Channel.Parked`, `Answered`, `Dtmf`, `HungUp`); the model answers with requests: answer, play prompts, ring an agent, transfer into a conference. Nothing in the model knows FreeSWITCH: the integration service maps each request to its event-socket command.

**A phone is sensitive data:** `@sensitive phone string?` on the call, and on the `dial` request, so the number is encrypted at rest and a forgotten rider's number is not dialed.

## The tests

The IVR's tests run on the PBX's fake: "A stranger hears the greeting and waits in the queue", "A call the PBX does not answer in 30 seconds ends", "Waiting, a caller hears every 30 seconds that they are next". The integration service's own tests run the same calls against FreeSWITCH in Docker, and with a UI build, an incoming call reaches an agent's softphone in Chromium over WebRTC.
