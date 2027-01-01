# Escapes on Discord, through n8n

When a team gets out, the game server sends the result to an [n8n](https://n8n.io)
workflow, and the workflow posts it in a Discord channel:

> **Level 3: Fight Back** escaped in **2:41**
> 1000 of 1000 points, grade S, wrong choices: 0
> Can you beat it? https://campus-evac.serverpod.space

- Only escapes are sent. The message holds the level, time, score, grade and
  number of wrong choices, and nothing about who played.
- It happens after the game is over, and the game never waits for it. If n8n is
  down, that message is lost, the server log has a warning, and the game goes on.
- Without the two settings below the server sends nothing. That is how it runs
  on a laptop.

The code is in `campus_evac_server/lib/src/escape_results.dart`. The workflow is
`escapes.json`. It holds no addresses or keys.

## Set it up

**1. Discord.** In the channel for the results, which has to be a text channel and not
a forum: Edit Channel, Integrations,
Webhooks, New Webhook, Copy Webhook URL. Anyone with this address can post in
the channel, so it only goes into n8n.

**2. A key.** n8n uses it to tell our server from strangers. In PowerShell, this
makes one, saves it in your user folder and copies it, without showing it:

```powershell
$b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); $k = -join ($b | ForEach-Object { $_.ToString('x2') }); [IO.File]::WriteAllText("$HOME\results-key.txt", $k); Set-Clipboard $k
```

**3. n8n.**

1. New workflow, three-dots menu, Import JSON, and pick `escapes.json`.
2. Open "A team escaped". Under the Header Auth credential make a new one, with
   the name `X-Results-Key` and the key as the value.
3. Open "Post on Discord". Make a new Discord Webhook credential with the
   address from step 1.
4. Publish the workflow. Then open "A team escaped" and copy its **Production
   URL**. The test URL only works while the editor is listening.

**4. The game server.** Save the Production URL in `results-address.txt` in your
user folder. Then, from `campus_evac_server`:

```powershell
scloud password set RESULTS_ADDRESS --from-file "$HOME\results-address.txt"
```

```powershell
scloud password set RESULTS_KEY --from-file "$HOME\results-key.txt"
```

The server reads them when it starts, so they count from the next deploy or
restart. Both end the games being played. Delete the two files afterwards.

**5. Try it.** After the start the server log says "Escapes are sent to n8n".
Finish a game on the live site. If nothing shows up, look at Executions in n8n
first, then at the server log.

To switch it off: `scloud password unset RESULTS_ADDRESS`, the same for
`RESULTS_KEY`, and restart. Unpublishing the workflow also stops the messages,
but then every escape leaves a warning in the log.
