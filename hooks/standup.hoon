::  standup: scheduled daily prompt with response collection
::
::  config:
::    'prompt' - cord, the standup prompt (default 'What are you working on today?')
::    'collect-window' - @dr, how long to collect responses (default ~h2)
::    'digest-nest' - cord, nest path of diary channel for digests
::                    format: 'kind/ship/name' e.g. 'diary/~zod/standups'
::                    (optional — if not set, summary is posted as reply in same channel)
::
::  state: ~ (stateless — uses cron for scheduling, wake for collection)
::
::  Behavior:
::    - On cron: post the prompt to the channel
::    - Schedule a wake for after the collect window
::    - On wake: post a summary noting the standup is complete
::
::  Setup:
::    1. Add hook and bind to a chat channel
::    2. Schedule with: -groups!hook-schedule id nest [%start ~d1 config]
::       (fires every 24h; set start time to your desired standup time)
::
|=  [=event:h =bowl:h]
^-  outcome:h
|^
=+  ;;(prompt=cord (~(gut by config.bowl) 'prompt' 'What are you working on today?'))
=+  ;;(collect-window=@dr (~(gut by config.bowl) 'collect-window' ~h2))
::  handle wake (collection window closed)
?:  ?=([%wake *] event)
  (handle-wake event)
::  handle cron (time to post prompt)
?:  ?=([%cron *] event)
  (handle-cron prompt collect-window)
::  pass through all other events
&+[[[%allowed event] ~] state.hook.bowl]
::
++  handle-cron
  |=  [prompt=cord collect-window=@dr]
  ^-  outcome:h
  ?~  channel.bowl
    &+[[[%allowed event] ~] state.hook.bowl]
  ::  post the prompt
  =/  prompt-effect=effect:h
    [%channels %channel nest.u.channel.bowl %post %add (create-essay prompt)]
  ::  schedule a wake to close collection
  =/  wake-id  (rsh [3 48] eny.bowl)
  =/  wake-effect=effect:h
    [%wait wake-id id.hook.bowl !>(event) (add now.bowl collect-window)]
  &+[[[%allowed event] ~[prompt-effect wake-effect]] state.hook.bowl]
::
++  handle-wake
  |=  =event:h
  ^-  outcome:h
  ?>  ?=([%wake *] event)
  ?~  channel.bowl
    &+[[[%allowed event] ~] state.hook.bowl]
  ::  post a closing message
  =/  close-msg=cord  '📋 Standup window is now closed. Check the thread above for today\'s updates.'
  =/  =effect:h
    [%channels %channel nest.u.channel.bowl %post %add (create-essay close-msg)]
  &+[[[%allowed event] ~[effect]] state.hook.bowl]
::
++  create-essay
  |=  msg=cord
  ^-  essay:c
  :*  :+  ~[[%inline ~[`inline:c`msg]]]
        our.bowl
        now.bowl
      [%chat ~]
      ~
      ~
  ==
--
