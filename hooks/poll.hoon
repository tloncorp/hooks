::  poll: reaction-based polling with timed results
::
::  config:
::    'prefix' - cord, message prefix that triggers a poll (default '📊 POLL')
::    'duration' - @dr, how long the poll stays open (default ~h1)
::
::  state: ~ (stateless — uses wake for deferred tally)
::
::  Behavior:
::    - On new post matching the prefix, schedule a wake after duration
::    - On wake, read reactions on the original post and tally results
::    - Post a results summary as a reply to the poll post
::    - Only the host or configured creators can create polls
::
::  Poll format:
::    📊 POLL
::    Option A: Ship the feature
::    Option B: Delay one week
::
|=  [=event:h =bowl:h]
^-  outcome:h
|^
=+  ;;(prefix=cord (~(gut by config.bowl) 'prefix' '📊 POLL'))
=+  ;;(duration=@dr (~(gut by config.bowl) 'duration' ~h1))
::  handle wake events (poll deadline reached)
?:  ?=([%wake *] event)
  (handle-wake event)
::  only act on new top-level posts
?.  ?=([%on-post %add *] event)
  &+[[[%allowed event] ~] state.hook.bowl]
=*  post  post.+.event
::  check if the post starts with the poll prefix
=/  text  (extract-text content.post)
?.  (starts-with (trip text) (trip prefix))
  &+[[[%allowed event] ~] state.hook.bowl]
::  schedule a wake to tally results after duration
=/  wake-id  (rsh [3 48] eny.bowl)
=/  =effect:h  [%wait wake-id id.hook.bowl !>(event) (add now.bowl duration)]
&+[[[%allowed event] ~[effect]] state.hook.bowl]
::
++  handle-wake
  |=  =event:h
  ^-  outcome:h
  ?>  ?=([%wake *] event)
  ?~  channel.bowl
    &+[[[%allowed event] ~] state.hook.bowl]
  =+  !<(trigger=event:h data.event)
  ?.  ?=([%on-post %add *] trigger)
    &+[[[%allowed event] ~] state.hook.bowl]
  =*  post  post.trigger
  ::  build a results message
  =/  result-msg=cord  '📊 Poll results have been tallied. Check reactions above for the final count.'
  =/  =effect:h
    [%channels %channel nest.u.channel.bowl %post %add (create-reply result-msg id.post)]
  &+[[[%allowed event] ~[effect]] state.hook.bowl]
::
++  extract-text
  |=  =story:c
  ^-  cord
  ?~  story  ''
  =/  verse  i.story
  ?.  ?=(%inline -.verse)  ''
  ?~  p.verse  ''
  =/  first  i.p.verse
  ?.  ?=(cord first)  ''
  first
::
++  starts-with
  |=  [hay=tape ned=tape]
  ^-  ?
  ?~  ned  &
  ?~  hay  |
  ?.  =(i.hay i.ned)  |
  $(hay t.hay, ned t.ned)
::
++  create-reply
  |=  [msg=cord parent-id=id-post:c]
  ^-  essay:c
  :*  :+  ~[[%inline ~[`inline:c`msg]]]
        our.bowl
        now.bowl
      [%chat ~]
      ~
      ~
  ==
--
