::  welcome-mat: auto-welcome new members who post for the first time
::
::  config:
::    'welcome-msg' - cord, welcome message template (default: 'Welcome aboard, {author}!')
::                    Use {author} as placeholder for the ship name
::
::  state: (set ship) - ships that have already been welcomed
::
::  Behavior:
::    - On first post from a new author in the channel, post a welcome
::    - Only fires once per author (tracked in state)
::    - Host ship is exempt (no self-welcome)
::
::  Note: hooks currently cannot observe group join events directly,
::  so we trigger on first message instead. A future %on-join event
::  type would allow welcoming before any post.
::
|=  [=event:h =bowl:h]
^-  outcome:h
|^
=+  ;;(welcome-msg=cord (~(gut by config.bowl) 'welcome-msg' 'Welcome aboard, {author}!'))
=+  !<(welcomed=(set ship) state.hook.bowl)
::  only act on new top-level posts
?.  ?=([%on-post %add *] event)
  &+[[[%allowed event] ~] !>(welcomed)]
=*  post  post.+.event
=/  author  author.post
::  skip if host or already welcomed
?:  =(author our.bowl)
  &+[[[%allowed event] ~] !>(welcomed)]
?:  (~(has in welcomed) author)
  &+[[[%allowed event] ~] !>(welcomed)]
::  new author — send welcome
?~  channel.bowl
  &+[[[%allowed event] ~] !>(welcomed)]
=/  msg=cord  (replace-author welcome-msg author)
=/  =effect:h
  [%channels %channel nest.u.channel.bowl %post %add (create-essay msg)]
&+[[[%allowed event] ~[effect]] !>((~(put in welcomed) author))]
::
++  replace-author
  |=  [template=cord =ship]
  ^-  cord
  =/  author-text=tape  (scow %p ship)
  =/  tmpl=tape  (trip template)
  =/  needle=tape  "{author}"
  =/  result=tape  ~
  |-
  ?~  tmpl  (crip (flop result))
  ?:  (starts-with tmpl needle)
    $(tmpl (slag (lent needle) tmpl), result (weld (flop author-text) result))
  $(result [i.tmpl result], tmpl t.tmpl)
::
++  starts-with
  |=  [hay=tape ned=tape]
  ^-  ?
  ?~  ned  &
  ?~  hay  |
  ?.  =(i.hay i.ned)  |
  $(hay t.hay, ned t.ned)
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
