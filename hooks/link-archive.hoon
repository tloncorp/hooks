::  link-archive: auto-archive URLs from chat to a heap/gallery channel
::
::  config:
::    'archive-nest' - cord, nest of the heap channel to archive into
::                     format: 'heap/~ship/name' (required)
::
::  state: (set cord) - URLs already archived (deduplication)
::
::  Behavior:
::    - On new post, scan inline content for URLs (link inlines)
::    - For each new URL found, post it to the archive channel
::    - Caption includes the original author's @p
::    - Deduplicates: same URL won't be archived twice
::
|=  [=event:h =bowl:h]
^-  outcome:h
|^
=+  ;;(archive-nest=cord (~(gut by config.bowl) 'archive-nest' ''))
=+  !<(archived=(set cord) state.hook.bowl)
::  only act on new top-level posts
?.  ?=([%on-post %add *] event)
  &+[[[%allowed event] ~] !>(archived)]
::  need a configured archive nest
?:  =('' archive-nest)
  &+[[[%allowed event] ~] !>(archived)]
=*  post  post.+.event
=/  author  author.post
::  extract all URLs from the post content
=/  urls=(list cord)  (extract-urls content.post)
::  filter out already-archived URLs
=/  new-urls=(list cord)
  %+  murn  urls
  |=  url=cord
  ?:  (~(has in archived) url)  ~
  `url
::  build effects for each new URL
=/  effects=(list effect:h)
  %+  turn  new-urls
  |=  url=cord
  ^-  effect:h
  =/  caption=cord  (crip "{(trip url)} (shared by {(scow %p author)})")
  =/  dest=nest:c  (parse-nest archive-nest)
  [%channels %channel dest %post %add (create-link-essay url caption)]
::  update archived set
=/  new-archived=(set cord)
  %-  ~(gas in archived)
  new-urls
&+[[[%allowed event] effects] !>(new-archived)]
::
++  extract-urls
  |=  =story:c
  ^-  (list cord)
  =/  result=(list cord)  ~
  |-
  ?~  story  result
  =/  verse  i.story
  ?.  ?=(%inline -.verse)
    $(story t.story)
  $(story t.story, result (weld result (extract-urls-from-inlines p.verse)))
::
++  extract-urls-from-inlines
  |=  inlines=(list inline:c)
  ^-  (list cord)
  =/  result=(list cord)  ~
  |-
  ?~  inlines  result
  =/  inl  i.inlines
  ?+  inl  $(inlines t.inlines)
      [%link *]
    $(inlines t.inlines, result [p.inl result])
  ::
      [%italics *]
    $(inlines t.inlines, result (weld result (extract-urls-from-inlines p.inl)))
  ::
      [%bold *]
    $(inlines t.inlines, result (weld result (extract-urls-from-inlines p.inl)))
  ::
      [%strike *]
    $(inlines t.inlines, result (weld result (extract-urls-from-inlines p.inl)))
  ::
      [%blockquote *]
    $(inlines t.inlines, result (weld result (extract-urls-from-inlines p.inl)))
  ==
::
++  parse-nest
  |=  raw=cord
  ^-  nest:c
  ::  TODO: properly parse 'kind/~ship/name' from config cord
  ::  For now, archive to a heap channel on our ship with the config as name
  ::  Proper parsing requires a more robust cord splitter
  [%heap our.bowl raw]
::
++  create-link-essay
  |=  [url=cord caption=cord]
  ^-  essay:c
  :*  :+  ~[[%inline ~[[%link url caption]]]]
        our.bowl
        now.bowl
      [%heap ~]
      ~
      ~
  ==
--
