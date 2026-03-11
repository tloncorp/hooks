|%
+$  hook-id      @uv
+$  http-method  ?(%get %post %put %patch %delete)
+$  channel-kind  ?(%chat %diary %heap)
+$  channel-id   [kind=channel-kind =ship name=term]
::
+$  trigger
  $?  %post-add
      %post-edit
      %post-delete
      %reply-add
      %reply-delete
      %react
  ==
::
+$  condition
  $%  [%from-ship =ship]
      [%content-contains text=@t]
  ==
::
+$  auth-config
  $%  [%none ~]
      [%api-key header=@t key=@t]
      [%bearer token=@t]
      [%basic username=@t password=@t]
  ==
::
+$  hook-effect
  $%  [%webhook url=@t =http-method headers=(list [key=@t value=@t]) =auth-config]
      [%post-message channel=channel-id message=@t]
      [%forward channel=channel-id]
      [%react emoji=@t]
      [%delete ~]
  ==
::
+$  hook
  $:  name=@t
      =trigger
      channels=(list channel-id)
      conditions=(list condition)
      =hook-effect
      enabled=?
      created=@da
  ==
::
+$  log-entry
  $:  =hook-id
      event=@t
      channel=@t
      detail=@t
      status=@ud
      sent-at=@da
  ==
::
+$  action
  $%  [%add =hook]
      [%edit =hook-id =hook]
      [%del =hook-id]
      [%toggle =hook-id]
      [%test =hook-id]
      [%clear-logs ~]
  ==
--
