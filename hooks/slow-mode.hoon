::  slow-mode: enforce a per-author cooldown between posts
::
::  config:
::    'cooldown' - @dr, minimum time between posts per author (default ~m5)
::
::  state: (map ship @da) - last post time per author
::
::  Behavior:
::    - On new post, check if author posted within cooldown window
::    - If too soon: deny the post
::    - Thread replies are exempt (only top-level posts are rate-limited)
::    - Host ship is always exempt
::
|=  [=event:h =bowl:h]
^-  outcome:h
=+  ;;(cooldown=@dr (~(gut by config.bowl) 'cooldown' ~m5))
=+  !<(last-post=(map ship @da) state.hook.bowl)
::  only act on new top-level posts
?.  ?=([%on-post %add *] event)
  &+[[[%allowed event] ~] !>(last-post)]
=*  post  post.+.event
=/  author  author.post
::  host is always exempt
?:  =(author our.bowl)
  &+[[[%allowed event] ~] !>((~(put by last-post) author now.bowl))]
::  check last post time for this author
=/  last  (~(get by last-post) author)
?~  last
  ::  first post from this author, allow and record
  &+[[[%allowed event] ~] !>((~(put by last-post) author now.bowl))]
::  check if cooldown has elapsed
?:  (gte (sub now.bowl u.last) cooldown)
  ::  cooldown elapsed, allow and update
  &+[[[%allowed event] ~] !>((~(put by last-post) author now.bowl))]
::  too soon — deny the post
&+[[[%denied `'You are posting too quickly. Please wait before posting again.'] ~] !>(last-post)]
