/-  h=hooks, c=channels
/+  default-agent, dbug, server
|%
+$  versioned-state  $%([%1 =state-1])
+$  state-1
  $:  hooks=(map hook-id:h hook:h)
      logs=(list log-entry:h)
      subs=(set channel-id:h)
  ==
+$  card  card:agent:gall
+$  event-data
  $:  author=(unit @p)
      content-text=@t
      post-id=(unit id-post:c)
      essay=(unit essay:c)
  ==
--
::
%-  agent:dbug
=|  state-1
=*  state  -
^-  agent:gall
=<
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init
  ^-  (quip card _this)
  :_  this
  :~  [%pass /eyre/connect %arvo %e %connect [~ /apps/hooks/api] %hooks]
  ==
::
++  on-save  !>([%1 state])
::
++  on-load
  |=  old-state=vase
  ^-  (quip card _this)
  =/  old  (mule |.(!<(versioned-state old-state)))
  ?:  ?=(%| -.old)
    ~&  %hooks-fresh-state
    :_  this
    :~  [%pass /eyre/connect %arvo %e %connect [~ /apps/hooks/api] %hooks]
    ==
  ?-  -.p.old
      %1
    :_  this(state state-1.p.old)
    :~  [%pass /eyre/connect %arvo %e %connect [~ /apps/hooks/api] %hooks]
    ==
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  |^
  ?+  mark  (on-poke:def mark vase)
      %hooks-action
    ?>  =(src.bowl our.bowl)
    (handle-action !<(action:h vase))
  ::
      %handle-http-request
    =+  !<([eyre-id=@ta req=inbound-request:eyre] vase)
    (handle-http eyre-id req)
  ==
  ::
  ++  handle-action
    |=  act=action:h
    ^-  (quip card _this)
    ?-  -.act
        %add
      =/  hid=hook-id:h  `@uv`(sham eny.bowl)
      =/  hk=hook:h  hook.act(created now.bowl, enabled &)
      =.  hooks  (~(put by hooks) hid hk)
      =/  sub-cards  (sync-subs ~)
      [sub-cards this]
    ::
        %edit
      =/  old  (~(got by hooks) hook-id.act)
      =/  hk=hook:h  hook.act(created created.old, enabled enabled.old)
      =.  hooks  (~(put by hooks) hook-id.act hk)
      =/  sub-cards  (sync-subs ~)
      [sub-cards this]
    ::
        %del
      =.  hooks  (~(del by hooks) hook-id.act)
      =/  sub-cards  (sync-subs ~)
      [sub-cards this]
    ::
        %toggle
      =/  hk  (~(got by hooks) hook-id.act)
      =.  hooks  (~(put by hooks) hook-id.act hk(enabled !enabled.hk))
      =/  sub-cards  (sync-subs ~)
      [sub-cards this]
    ::
        %test
      =/  hk  (~(got by hooks) hook-id.act)
      =/  ch=channel-id:h  ?^(channels.hk i.channels.hk [%chat our.bowl %test])
      =/  evd=event-data  [`our.bowl 'test event' ~ ~]
      =/  [eff-cards=(list card) le=log-entry:h]
        (execute-effect hook-id.act hk ch trigger.hk evd our.bowl now.bowl)
      =/  new-logs=(list log-entry:h)  [le logs]
      =?  new-logs  (gth (lent new-logs) 100)
        (scag 100 new-logs)
      [eff-cards this(logs new-logs)]
    ::
        %clear-logs
      `this(logs ~)
    ==
  ::
  ++  sync-subs
    |=  extra-cards=(list card)
    ^-  (list card)
    =/  needed=(set channel-id:h)  (needed-channels hooks)
    =/  to-add  (~(dif in needed) subs)
    =/  to-del  (~(dif in subs) needed)
    =.  subs  needed
    ;:  weld
      extra-cards
      (turn ~(tap in to-add) subscribe-card)
      (turn ~(tap in to-del) unsubscribe-card)
    ==
  ::
  ::
  ++  handle-http
    |=  [eyre-id=@ta req=inbound-request:eyre]
    ^-  (quip card _this)
    =/  url=@t  url.request.req
    =/  met=method:http  method.request.req
    ?.  authenticated.req
      :_  this
      =/  redir=@t  (crip (weld "/~/login?redirect=" (trip url)))
      (give-http eyre-id 307 ~[['location' redir]] ~)
    ?:  =(%'GET' met)
      :_  this
      ?+  url
        (give-http eyre-id 404 ~[['content-type' 'text/plain']] (some (as-octs:mimes:html 'not found')))
      ::
          %'/apps/hooks/api/hooks'
        =/  hl=(list json)
          %+  turn  ~(tap by hooks)
          |=  [hid=hook-id:h hk=hook:h]
          (hook-to-json hid hk)
        =/  resp=@t  (en:json:html a+hl)
        (give-http eyre-id 200 ~[['content-type' 'application/json']] (some (as-octs:mimes:html resp)))
      ::
          %'/apps/hooks/api/logs'
        =/  ll=(list json)
          (turn (scag 100 logs) log-to-json)
        =/  resp=@t  (en:json:html a+ll)
        (give-http eyre-id 200 ~[['content-type' 'application/json']] (some (as-octs:mimes:html resp)))
      ==
    ?:  &(=(%'POST' met) =(url '/apps/hooks/api/action'))
      (handle-api-action eyre-id req)
    :_  this
    (give-http eyre-id 405 ~[['content-type' 'text/plain']] (some (as-octs:mimes:html 'method not allowed')))
  ::
  ++  handle-api-action
    |=  [eyre-id=@ta req=inbound-request:eyre]
    ^-  (quip card _this)
    =/  body-cord=@t
      ?~  body.request.req  ''
      `@t`q.u.body.request.req
    =/  jon=(unit json)  (de:json:html body-cord)
    ?~  jon
      :_  this
      (give-http eyre-id 400 ~[['content-type' 'text/plain']] (some (as-octs:mimes:html 'bad json')))
    =/  act  (parse-action u.jon)
    =/  [cards=(list card) new=_this]  (handle-action act)
    :_  new
    %+  weld  cards
    (give-http eyre-id 200 ~[['content-type' 'application/json']] (some (as-octs:mimes:html '{"ok":true}')))
  --
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+  path  (on-watch:def path)
      [%http-response *]  `this
  ==
::
++  on-leave  on-leave:def
++  on-peek   on-peek:def
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  |^
  ?+  wire  (on-agent:def wire sign)
      [%channel @ @ @ ~]
    (handle-channel wire sign)
  ::
      [%effect *]
    ?+  -.sign  `this
        %poke-ack
      ?~  p.sign  `this
      ~&  [%hooks-effect-failed wire]
      `this
    ==
  ==
  ::
  ++  handle-channel
    |=  [=^wire =sign:agent:gall]
    ^-  (quip card _this)
    ?>  ?=([%channel @ @ @ ~] wire)
    =/  k=@tas  `@tas`i.t.wire
    =/  s=@p   (slav %p i.t.t.wire)
    =/  n=term  `@tas`i.t.t.t.wire
    =/  ch=channel-id:h  [;;(kind:c k) s n]
    ?+  -.sign  (on-agent:def wire sign)
        %fact
      ?.  =(%channel-update p.cage.sign)
        `this
      =/  upd=update:c  !<(update:c q.cage.sign)
      (process-update ch upd)
    ::
        %watch-ack
      ?~  p.sign  `this
      ~&  [%hooks-sub-failed ch]
      `this(subs (~(del in subs) ch))
    ::
        %kick
      :_  this
      ~[(subscribe-card ch)]
    ==
  ::
  ++  process-update
    |=  [ch=channel-id:h upd=update:c]
    ^-  (quip card _this)
    =/  trig=(unit trigger:h)  (update-to-trigger u-channel.upd)
    ?~  trig  `this
    =/  evd=event-data  (get-event-data u-channel.upd)
    =/  cards=(list card)  ~
    =/  new-logs=(list log-entry:h)  ~
    =/  hlist  ~(tap by hooks)
    |-
    ?~  hlist
      =/  all-logs=(list log-entry:h)  (weld new-logs logs)
      =?  all-logs  (gth (lent all-logs) 100)
        (scag 100 all-logs)
      [cards this(logs all-logs)]
    =/  [hid=hook-id:h hk=hook:h]  i.hlist
    ?.  (hook-matches hk ch u.trig evd)
      $(hlist t.hlist)
    =/  [eff-cards=(list card) le=log-entry:h]
      (execute-effect hid hk ch u.trig evd our.bowl now.bowl)
    $(hlist t.hlist, cards (weld cards eff-cards), new-logs [le new-logs])
  ::
  ++  hook-matches
    |=  [hk=hook:h ch=channel-id:h trig=trigger:h evd=event-data]
    ^-  ?
    ?.  enabled.hk  |
    ?.  =(trigger.hk trig)  |
    ?:  &(!=(~ channels.hk) !(~(has in (silt channels.hk)) ch))  |
    (check-conditions conditions.hk evd)
  ::
  ++  check-conditions
    |=  [conds=(list condition:h) evd=event-data]
    ^-  ?
    ?~  conds  &
    ?-  -.i.conds
        %from-ship
      ?~  author.evd  |
      ?.  =(ship.i.conds u.author.evd)  |
      $(conds t.conds)
    ::
        %content-contains
      $(conds t.conds)  :: TODO: implement content search
    ==
  --
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?+  wire  (on-arvo:def wire sign-arvo)
      [%eyre *]  `this
  ::
      [%webhook @ @ ~]
    =/  hid  (slav %uv i.t.wire)
    ?.  ?=([%iris %http-response *] sign-arvo)
      `this
    =/  cr  client-response.sign-arvo
    ?.  ?=(%finished -.cr)
      `this
    =/  status  status-code.response-header.cr
    =/  body=@t
      ?~  full-file.cr  ''
      =/  raw  `@t`q.data.u.full-file.cr
      ?:  (gth (met 3 raw) 1.000)
        (end [3 1.000] raw)
      raw
    =/  hk  (~(get by hooks) hid)
    =/  wurl=@t  ?~(hk '' ?:(?=(%webhook -.hook-effect.u.hk) url.hook-effect.u.hk ''))
    =/  le=log-entry:h  [hid 'webhook' wurl body status now.bowl]
    =/  new-logs=(list log-entry:h)  [le logs]
    =?  new-logs  (gth (lent new-logs) 100)
      (scag 100 new-logs)
    `this(logs new-logs)
  ==
::
++  on-fail   on-fail:def
--
::
::  --- pure helpers ---
::
|%
++  give-http
  |=  [eyre-id=@ta status=@ud headers=(list [@t @t]) body=(unit octs)]
  ^-  (list card)
  =/  hp=path  /http-response/[eyre-id]
  :~  [%give %fact ~[hp] %http-response-header !>(`response-header:http`[status headers])]
      [%give %fact ~[hp] %http-response-data !>(`(unit octs)`body)]
      [%give %kick ~[hp] ~]
  ==
::
++  subscribe-card
  |=  ch=channel-id:h
  ^-  card
  =/  wir=wire  /channel/[`@ta`kind.ch]/(scot %p ship.ch)/[`@ta`name.ch]
  =/  pth=path  /[`@ta`kind.ch]/[`@ta`name.ch]/updates
  [%pass wir %agent [ship.ch %channels-server] %watch pth]
::
++  unsubscribe-card
  |=  ch=channel-id:h
  ^-  card
  =/  wir=wire  /channel/[`@ta`kind.ch]/(scot %p ship.ch)/[`@ta`name.ch]
  [%pass wir %agent [ship.ch %channels-server] %leave ~]
::
++  needed-channels
  |=  hm=(map hook-id:h hook:h)
  ^-  (set channel-id:h)
  =/  acc=(set channel-id:h)  ~
  =/  hlist=(list hook:h)  ~(val by hm)
  |-
  ?~  hlist  acc
  ?.  enabled.i.hlist  $(hlist t.hlist)
  =/  chs=(list channel-id:h)  channels.i.hlist
  |-
  ?~  chs  ^$(hlist t.hlist)
  $(chs t.chs, acc (~(put in acc) i.chs))
::
++  channel-to-text
  |=  ch=channel-id:h
  ^-  @t
  (crip "{(trip `@t`kind.ch)}/{(trip (scot %p ship.ch))}/{(trip `@t`name.ch)}")
::
++  update-to-trigger
  |=  =u-channel:c
  ^-  (unit trigger:h)
  ?.  ?=([%post *] u-channel)  ~
  =/  up  u-post.u-channel
  ?-  -.up
      %set
    ?:  ?=(%& -.post.up)  `%post-add
    `%post-delete
  ::
      %essay  `%post-edit
      %reacts  `%react
  ::
      %reply
    =/  ur  u-reply.up
    ?-  -.ur
        %set
      ?:  ?=(%& -.reply.ur)  `%reply-add
      `%reply-delete
    ::
        %reacts  ~
    ==
  ==
::
++  get-event-data
  |=  =u-channel:c
  ^-  event-data
  ?.  ?=([%post *] u-channel)  [~ '' ~ ~]
  =/  pid  `id.u-channel
  =/  up  u-post.u-channel
  ?+  -.up  [~ '' pid ~]
      %set
    ?.  ?=(%& -.post.up)  [~ '' pid ~]
    =/  vp  +.post.up
    =/  ess=essay:c  +.+.vp
    =/  auth=@p  ?@(author.ess author.ess ship.author.ess)
    [`auth (story-to-text content.ess) pid `ess]
  ::
      %essay
    =/  ess  essay.+.up
    =/  auth=@p  ?@(author.ess author.ess ship.author.ess)
    [`auth (story-to-text content.ess) pid `ess]
  ::
      %reply
    =/  ur  u-reply.up
    ?.  ?=([%set [%& *]] ur)  [~ '' pid ~]
    =/  vr  +.reply.ur
    =/  mem  +.+.vr
    =/  auth=@p  ?@(author.mem author.mem ship.author.mem)
    [`auth (story-to-text content.mem) pid ~]
  ==
::
++  story-to-text
  |=  =story:c
  ^-  @t
  =/  acc=tape  ~
  |-
  ?~  story  (crip acc)
  =/  v  i.story
  ?.  ?=([%inline *] v)
    $(story t.story)
  $(story t.story, acc (weld acc (inlines-to-text p.v)))
::
++  inlines-to-text
  |=  ils=(list inline:c)
  ^-  tape
  =/  acc=tape  ~
  |-
  ?~  ils  acc
  =/  il  i.ils
  ?@  il
    $(ils t.ils, acc (weld acc (trip il)))
  ?+  -.il  $(ils t.ils)
    %break  $(ils t.ils, acc (weld acc " "))
    %ship   $(ils t.ils, acc (weld acc (trip (scot %p +.il))))
    %link   $(ils t.ils, acc (weld acc (trip q.il)))
    %inline-code  $(ils t.ils, acc (weld acc (trip p.il)))
    ?(%italics %bold %strike %blockquote)
      $(ils t.ils, acc (weld acc (inlines-to-text p.il)))
  ==
::
++  fire-webhook
  |=  [hid=hook-id:h eff=hook-effect:h body=@t now=@da]
  ^-  (list card)
  ?>  ?=(%webhook -.eff)
  =/  hdrs=(list [key=@t value=@t])
    (weld headers.eff ~[['content-type' 'application/json']])
  =/  hdrs=(list [key=@t value=@t])
    ?-  -.auth-config.eff
        %none     hdrs
        %api-key  [[header.auth-config.eff key.auth-config.eff] hdrs]
        %bearer   [['authorization' (crip (weld "Bearer " (trip token.auth-config.eff)))] hdrs]
        %basic
      =/  creds=@t
        (en:base64:mimes:html (as-octs:mimes:html (crip (weld (trip username.auth-config.eff) (weld ":" (trip password.auth-config.eff))))))
      [['authorization' (crip (weld "Basic " (trip creds)))] hdrs]
    ==
  =/  met=method:http
    ?-  http-method.eff
      %get     %'GET'
      %post    %'POST'
      %put     %'PUT'
      %patch   %'PATCH'
      %delete  %'DELETE'
    ==
  =/  =request:http  [met url.eff hdrs (some (as-octs:mimes:html body))]
  :~  [%pass /webhook/(scot %uv hid)/(scot %da now) %arvo %i %request request [redirects=5 retries=3]]
  ==
::
++  execute-effect
  |=  [hid=hook-id:h hk=hook:h ch=channel-id:h trig=trigger:h evd=event-data our=@p now=@da]
  ^-  [(list card) log-entry:h]
  =/  ch-text=@t  (channel-to-text ch)
  ?-  -.hook-effect.hk
      %webhook
    =/  body-json=json
      %-  pairs:enjs:format
      :~  ['event' s+`@t`trig]
          ['channel' s+ch-text]
          ['source' s+?~(author.evd '' (scot %p u.author.evd))]
          ['content' s+content-text.evd]
          ['timestamp' (numb:enjs:format `@ud`(div (sub now ~1970.1.1) ~s1))]
      ==
    =/  body=@t  (en:json:html body-json)
    =/  cards  (fire-webhook hid hook-effect.hk body now)
    [cards [hid `@t`trig ch-text 'webhook fired' 0 now]]
  ::
      %post-message
    =/  target  channel.hook-effect.hk
    =/  =nest:c  [kind.target ship.target name.target]
    =/  il=inline:c  message.hook-effect.hk
    =/  vs=verse:c  [%inline ~[il]]
    =/  content=story:c  ~[vs]
    =/  =memo:c  [content our now]
    =/  msg-essay=essay:c  [memo [kind.target ~] ~ ~]
    =/  act=a-channels:c  [%channel nest [%post [%add msg-essay]]]
    =/  cards=(list card)
      ~[[%pass /effect/(scot %uv hid) %agent [ship.target %channels-server] %poke %channel-action !>(act)]]
    [cards [hid `@t`trig ch-text 'message posted' 200 now]]
  ::
      %forward
    ?~  essay.evd
      [~ [hid `@t`trig ch-text 'no essay to forward' 0 now]]
    =/  target  channel.hook-effect.hk
    =/  =nest:c  [kind.target ship.target name.target]
    =/  act=a-channels:c  [%channel nest [%post [%add u.essay.evd]]]
    =/  cards=(list card)
      ~[[%pass /effect/(scot %uv hid) %agent [ship.target %channels-server] %poke %channel-action !>(act)]]
    [cards [hid `@t`trig ch-text 'post forwarded' 200 now]]
  ::
      %react
    ?~  post-id.evd
      [~ [hid `@t`trig ch-text 'no post to react to' 0 now]]
    =/  =nest:c  [kind.ch ship.ch name.ch]
    =/  act=a-channels:c  [%channel nest [%post [%add-react u.post-id.evd our emoji.hook-effect.hk]]]
    =/  cards=(list card)
      ~[[%pass /effect/(scot %uv hid) %agent [ship.ch %channels-server] %poke %channel-action !>(act)]]
    [cards [hid `@t`trig ch-text 'reaction added' 200 now]]
  ::
      %delete
    ?~  post-id.evd
      [~ [hid `@t`trig ch-text 'no post to delete' 0 now]]
    =/  =nest:c  [kind.ch ship.ch name.ch]
    =/  act=a-channels:c  [%channel nest [%post [%del u.post-id.evd]]]
    =/  cards=(list card)
      ~[[%pass /effect/(scot %uv hid) %agent [ship.ch %channels-server] %poke %channel-action !>(act)]]
    [cards [hid `@t`trig ch-text 'post deleted' 200 now]]
  ==
::
++  hook-to-json
  |=  [hid=hook-id:h hk=hook:h]
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+(scot %uv hid)]
      ['name' s+name.hk]
      ['trigger' s+`@t`trigger.hk]
      ['channels' a+(turn channels.hk channel-id-to-json)]
      ['conditions' a+(turn conditions.hk condition-to-json)]
      ['effect' (effect-to-json hook-effect.hk)]
      ['enabled' b+enabled.hk]
      ['created' (numb:enjs:format `@ud`(div (sub created.hk ~1970.1.1) ~s1))]
  ==
::
++  channel-id-to-json
  |=  ch=channel-id:h
  ^-  json
  %-  pairs:enjs:format
  :~  ['kind' s+`@t`kind.ch]
      ['ship' s+(scot %p ship.ch)]
      ['name' s+`@t`name.ch]
  ==
::
++  condition-to-json
  |=  cond=condition:h
  ^-  json
  ?-  -.cond
    %from-ship  (pairs:enjs:format ~[['type' s+'from-ship'] ['ship' s+(scot %p ship.cond)]])
    %content-contains  (pairs:enjs:format ~[['type' s+'content-contains'] ['text' s+text.cond]])
  ==
::
++  effect-to-json
  |=  eff=hook-effect:h
  ^-  json
  ?-  -.eff
      %webhook
    %-  pairs:enjs:format
    :~  ['type' s+'webhook']
        ['url' s+url.eff]
        ['method' s+`@t`http-method.eff]
        ['headers' a+(turn headers.eff |=([k=@t v=@t] (pairs:enjs:format ~[['key' s+k] ['value' s+v]])))]
        ['auth' (auth-to-json auth-config.eff)]
    ==
  ::
      %post-message
    %-  pairs:enjs:format
    :~  ['type' s+'post-message']
        ['channel' (channel-id-to-json channel.eff)]
        ['message' s+message.eff]
    ==
  ::
      %forward
    %-  pairs:enjs:format
    :~  ['type' s+'forward']
        ['channel' (channel-id-to-json channel.eff)]
    ==
  ::
      %react
    (pairs:enjs:format ~[['type' s+'react'] ['emoji' s+emoji.eff]])
  ::
      %delete
    (pairs:enjs:format ~[['type' s+'delete']])
  ==
::
++  auth-to-json
  |=  ac=auth-config:h
  ^-  json
  ?-  -.ac
    %none     (pairs:enjs:format ~[['type' s+'none']])
    %api-key  (pairs:enjs:format ~[['type' s+'api-key'] ['header' s+header.ac] ['key' s+key.ac]])
    %bearer   (pairs:enjs:format ~[['type' s+'bearer'] ['token' s+token.ac]])
    %basic    (pairs:enjs:format ~[['type' s+'basic'] ['username' s+username.ac] ['password' s+password.ac]])
  ==
::
++  log-to-json
  |=  le=log-entry:h
  ^-  json
  %-  pairs:enjs:format
  :~  ['hookId' s+(scot %uv hook-id.le)]
      ['event' s+event.le]
      ['channel' s+channel.le]
      ['detail' s+detail.le]
      ['status' (numb:enjs:format status.le)]
      ['sentAt' (numb:enjs:format `@ud`(div (sub sent-at.le ~1970.1.1) ~s1))]
  ==
::
++  parse-action
  |=  jon=json
  ^-  action:h
  ?>  ?=([%o *] jon)
  =/  omap=(map @t json)  p.jon
  ?:  (~(has by omap) 'add')
    [%add (parse-hook (~(got by omap) 'add'))]
  ?:  (~(has by omap) 'edit')
    =/  val=json  (~(got by omap) 'edit')
    ?>  ?=([%o *] val)
    =/  m=(map @t json)  p.val
    [%edit (slav %uv (so:dejs:format (~(got by m) 'id'))) (parse-hook val)]
  ?:  (~(has by omap) 'del')
    =/  val=json  (~(got by omap) 'del')
    ?>  ?=([%o *] val)
    [%del (slav %uv (so:dejs:format (~(got by p.val) 'id')))]
  ?:  (~(has by omap) 'toggle')
    =/  val=json  (~(got by omap) 'toggle')
    ?>  ?=([%o *] val)
    [%toggle (slav %uv (so:dejs:format (~(got by p.val) 'id')))]
  ?:  (~(has by omap) 'test')
    =/  val=json  (~(got by omap) 'test')
    ?>  ?=([%o *] val)
    [%test (slav %uv (so:dejs:format (~(got by p.val) 'id')))]
  ?:  (~(has by omap) 'clear-logs')
    [%clear-logs ~]
  !!
::
++  parse-hook
  |=  jon=json
  ^-  hook:h
  ?>  ?=([%o *] jon)
  =/  m=(map @t json)  p.jon
  :*  (so:dejs:format (~(got by m) 'name'))
      (parse-trigger (~(got by m) 'trigger'))
      (parse-channels (~(got by m) 'channels'))
      (parse-conditions (~(got by m) 'conditions'))
      (parse-effect (~(got by m) 'effect'))
      &
      *@da
  ==
::
++  parse-trigger
  |=  jon=json
  ^-  trigger:h
  =/  t=@t  (so:dejs:format jon)
  ?+  t  %post-add
    %'post-add'      %post-add
    %'post-edit'     %post-edit
    %'post-delete'   %post-delete
    %'reply-add'     %reply-add
    %'reply-delete'  %reply-delete
    %'react'         %react
  ==
::
++  parse-channels
  |=  jon=json
  ^-  (list channel-id:h)
  ?>  ?=([%a *] jon)
  %+  turn  p.jon
  |=  j=json
  ?>  ?=([%o *] j)
  =/  m=(map @t json)  p.j
  :+  (parse-channel-kind (~(got by m) 'kind'))
    (slav %p (so:dejs:format (~(got by m) 'ship')))
  `@tas`(so:dejs:format (~(got by m) 'name'))
::
++  parse-channel-kind
  |=  jon=json
  ^-  channel-kind:h
  =/  k=@t  (so:dejs:format jon)
  ?+  k  %chat
    %'chat'   %chat
    %'diary'  %diary
    %'heap'   %heap
  ==
::
++  parse-conditions
  |=  jon=json
  ^-  (list condition:h)
  ?>  ?=([%a *] jon)
  %+  turn  p.jon
  |=  j=json
  ?>  ?=([%o *] j)
  =/  m=(map @t json)  p.j
  =/  typ=@t  (so:dejs:format (~(got by m) 'type'))
  ?+  typ  [%from-ship ~zod]
    %'from-ship'  [%from-ship (slav %p (so:dejs:format (~(got by m) 'ship')))]
    %'content-contains'  [%content-contains (so:dejs:format (~(got by m) 'text'))]
  ==
::
++  parse-effect
  |=  jon=json
  ^-  hook-effect:h
  ?>  ?=([%o *] jon)
  =/  m=(map @t json)  p.jon
  =/  typ=@t  (so:dejs:format (~(got by m) 'type'))
  ?+  typ  [%delete ~]
      %'webhook'
    :*  %webhook
        (so:dejs:format (~(got by m) 'url'))
        (parse-method (~(got by m) 'method'))
        (parse-headers (~(got by m) 'headers'))
        (parse-auth (~(got by m) 'auth'))
    ==
  ::
      %'post-message'
    :+  %post-message
      (parse-channel-id (~(got by m) 'channel'))
    (so:dejs:format (~(got by m) 'message'))
  ::
      %'forward'
    [%forward (parse-channel-id (~(got by m) 'channel'))]
  ::
      %'react'
    [%react (so:dejs:format (~(got by m) 'emoji'))]
  ::
      %'delete'
    [%delete ~]
  ==
::
++  parse-channel-id
  |=  jon=json
  ^-  channel-id:h
  ?>  ?=([%o *] jon)
  =/  m=(map @t json)  p.jon
  :+  (parse-channel-kind (~(got by m) 'kind'))
    (slav %p (so:dejs:format (~(got by m) 'ship')))
  `@tas`(so:dejs:format (~(got by m) 'name'))
::
++  parse-method
  |=  jon=json
  ^-  http-method:h
  =/  m=@t  (so:dejs:format jon)
  ?+  m  %post
    %'get'     %get
    %'post'    %post
    %'put'     %put
    %'patch'   %patch
    %'delete'  %delete
  ==
::
++  parse-headers
  |=  jon=json
  ^-  (list [key=@t value=@t])
  ?>  ?=([%a *] jon)
  %+  turn  p.jon
  |=  j=json
  ?>  ?=([%o *] j)
  :-  (so:dejs:format (~(got by p.j) 'key'))
  (so:dejs:format (~(got by p.j) 'value'))
::
++  parse-auth
  |=  jon=json
  ^-  auth-config:h
  ?>  ?=([%o *] jon)
  =/  m=(map @t json)  p.jon
  =/  typ=@t  (so:dejs:format (~(got by m) 'type'))
  ?+  typ  [%none ~]
    %'api-key'  [%api-key (so:dejs:format (~(got by m) 'header')) (so:dejs:format (~(got by m) 'key'))]
    %'bearer'   [%bearer (so:dejs:format (~(got by m) 'token'))]
    %'basic'    [%basic (so:dejs:format (~(got by m) 'username')) (so:dejs:format (~(got by m) 'password'))]
  ==
--
