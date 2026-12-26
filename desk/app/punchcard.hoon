::  punchcard: a grid of buttons; each press adds a line to your text file
::
::    The state is the log file itself (punchcard.txt), kept byte for byte,
::    plus the buttons (names, colors, order) as a separate piece of JSON
::    text from the page.  Each line is written by the page: the local
::    date and time, a space, and the name of the button pressed.
::
::    web (only for you, logged in):
::      GET       /apps/punchcard                 the page (site/index.html)
::      GET       /apps/punchcard/punchcard.txt   the file, exactly as stored
::      PUT/POST  /apps/punchcard/punchcard.txt   replace the file
::      POST      /apps/punchcard/punch           add the body as a new line
::      GET/PUT   /apps/punchcard/settings        the buttons (json text)
::
::    dojo:
::      .^(wain %gx /=punchcard=/punchcard/txt)        read it, one cord per line
::      :punchcard &txt ~['2026-12-24T10:41:12-05:00 Coffee']   replace it
::
/+  default-agent, dbug, server
|%
+$  versioned-state  $%(state-0)
+$  state-0  [%0 file=octs settings=@t]
+$  card  card:agent:gall
::
++  give
  |=  [eyre-id=@ta sp=simple-payload:http]
  ^-  (list card)
  (give-simple-payload:app:server eyre-id sp)
::
++  reply
  |=  [type=@t body=octs]
  ^-  simple-payload:http
  :_  `body
  :-  200
  :~  ['content-type' type]
      ['cache-control' 'no-store']
  ==
::
++  page
  |=  =bowl:gall
  ^-  simple-payload:http
  =/  pax=path
    /(scot %p our.bowl)/[q.byk.bowl]/(scot %da now.bowl)/site/index/html
  (reply 'text/html; charset=utf-8' (as-octs:mimes:html .^(@t %cx pax)))
::
++  got-body
  |=  req=inbound-request:eyre
  ^-  octs
  ?~(body.request.req [0 0] u.body.request.req)
::
::  join two pieces of bytes
::
++  cat-octs
  |=  [a=octs b=octs]
  ^-  octs
  [(add p.a p.b) (can 3 ~[[p.a q.a] [p.b q.b]])]
::
::  does it end with a line break (or is it empty)?
::
++  ends-line
  |=  a=octs
  ^-  ?
  ?:  =(0 p.a)  %.y
  =((cut 3 [(dec p.a) 1] q.a) 10)
--
::
%-  agent:dbug
=|  state-0
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init
  ^-  (quip card _this)
  :_  this
  [%pass /eyre/connect %arvo %e %connect [~ /apps/punchcard] dap.bowl]~
::
++  on-save  !>(state)
++  on-load
  |=  old-vase=vase
  ^-  (quip card _this)
  =/  old  !<(versioned-state old-vase)
  ?-  -.old
    %0  `this(state old)
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
  ::  replace the whole file from the dojo
  ::
      %txt
    ?>  =(src.bowl our.bowl)
    =/  ls=wain  !<(wain vase)
    =/  new=@t  (rap 3 (turn ls |=(l=@t (cat 3 l '\0a'))))
    `this(file (as-octs:mimes:html new))
  ::
      %handle-http-request
    =/  [eyre-id=@ta req=inbound-request:eyre]
      !<([@ta inbound-request:eyre] vase)
    ::  anyone but you, logged in, is sent to the login page
    ::
    ?.  &(authenticated.req =(src.bowl our.bowl))
      [(give eyre-id (login-redirect:gen:server request.req)) this]
    =/  rl=request-line:server  (parse-request-line:server url.request.req)
    =/  meth  method.request.req
    =/  put=?  ?=(?(%'PUT' %'POST') meth)
    ::  the log file
    ::
    ?:  ?=([[%apps %punchcard %punchcard ~] [~ %txt]] [site.rl ext.rl])
      ?:  ?=(%'GET' meth)
        [(give eyre-id (reply 'text/plain; charset=utf-8' file)) this]
      ?.  put  [(give eyre-id [[405 ~] ~]) this]
      =/  new=octs  (got-body req)
      [(give eyre-id (reply 'text/plain; charset=utf-8' new)) this(file new)]
    ::  a button press: add the body as a new line at the end
    ::
    ?:  ?=([[%apps %punchcard %punch ~] ~] [site.rl ext.rl])
      ?.  ?=(%'POST' meth)  [(give eyre-id [[405 ~] ~]) this]
      =/  add=octs  (got-body req)
      ?:  =(0 p.add)  [(give eyre-id [[400 ~] ~]) this]
      =/  base=octs  ?:((ends-line file) file (cat-octs file [1 10]))
      =/  line=octs  ?:((ends-line add) add (cat-octs add [1 10]))
      =/  new=octs  (cat-octs base line)
      [(give eyre-id (reply 'text/plain; charset=utf-8' new)) this(file new)]
    ::  the buttons
    ::
    ?:  ?=([[%apps %punchcard %settings ~] ~] [site.rl ext.rl])
      ?:  ?=(%'GET' meth)
        =/  s=@t  ?:(=('' settings) '{}' settings)
        [(give eyre-id (reply 'application/json; charset=utf-8' (as-octs:mimes:html s))) this]
      ?.  put  [(give eyre-id [[405 ~] ~]) this]
      =/  new=@t  q:(got-body req)
      [(give eyre-id (reply 'application/json; charset=utf-8' (got-body req))) this(settings new)]
    ::  anything else is the page
    ::
    ?.  ?=(%'GET' meth)
      [(give eyre-id [[405 ~] ~]) this]
    [(give eyre-id (page bowl)) this]
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+  path  (on-peek:def path)
    [%x %punchcard ~]  ``txt+!>((to-wain:format q.file))
  ==
::
::  the only subscriptions are eyre's, to send web responses
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+  path  (on-watch:def path)
    [%http-response *]  `this
  ==
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?+  wire  (on-arvo:def wire sign-arvo)
    [%eyre %connect ~]  `this
  ==
::
++  on-leave  on-leave:def
++  on-agent  on-agent:def
++  on-fail   on-fail:def
--
