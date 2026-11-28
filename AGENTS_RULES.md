## Regole del progetto Da leggere e sapere sempre prima di eseguire una task

- Scrivere e modificare tutto il codice nei file sorgente locali del progetto aperto in VS Code. I sorgenti locali sono la fonte di riferimento. Usare Rojo per sincronizzare in Roblox Studio tutti i file mappati dalla configurazione del progetto. Le modifiche agli script e ai moduli devono partire dai sorgenti locali, senza modificare il codice direttamente in Studio o tramite Roblox Studio MCP. Usare Studio per verificare la sincronizzazione e provare il gioco.

- Aggiungere solo elementi e comportamenti richiesti esplicitamente nel prompt dell'utente. Questa regola vale anche per testi, etichette, UI, pulsanti, notifiche, suoni, effetti e indicatori di caricamento. Se una soluzione propone un nuovo elemento visibile o una nuova funzionalita, chiedere prima il permesso dell'utente.

- Per qualsiasi importazione o caricamento di asset in Roblox Studio (modelli 3D, mesh, texture, immagini, icone, asset UI, audio, animazioni e altri asset), usare sempre gli strumenti MCP di Roblox e Roblox Open Cloud, incluso `open_cloud_invoke` per gli upload e gli strumenti MCP per inserimento e configurazione nell'esperienza corretta. Non usare Computer Use, browser, finestre di importazione manuale o altri canali come alternativa. Se mancano una capability, un permesso MCP/Cloud o l'accesso alla cartella locale, spiegare il blocco specifico e chiedere solo l'abilitazione necessaria, senza aggirarlo con un altro metodo.

- Rispettare rigorosamente il perimetro del prompt: implementare solo quanto richiesto e le modifiche strettamente necessarie a farlo funzionare. Non aggiungere funzionalita, refactoring, cambi di architettura o modifiche ad altri sistemi non richiesti. Non estendere una richiesta relativa ai container a podium, plot o altri oggetti, e non spostare logica o modelli tra client e server senza una richiesta esplicita. In caso di ambiguita che comporti un ampliamento del perimetro, chiedere chiarimenti prima di procedere.

- Quando si usa `NetworkSecurity.CDSecurity`, la stringa del secondo argomento, usata come chiave del cooldown, deve essere esattamente il nome della funzione o del metodo che effettua la chiamata, rispettando maiuscole e minuscole e senza prefissi o suffissi aggiuntivi. Esempio: dentro `function PullService:ClientRemoveRequest(Player: Player)` usare `NetworkSecurity.CDSecurity(Player, "ClientRemoveRequest", 2)`. Se si rinomina la funzione, aggiornare anche questa chiave. Non usare il nome del modulo, del canale o una chiave generica al posto del nome della funzione.
- Coerenza obbligatoria tra dichiarazioni e chiamate: se un modulo usa metodi dichiarati con `:`, tutte le sue funzioni esportate devono essere dichiarate e chiamate con `:`. Non aggiungere funzioni esportate con `.` in un modulo che usa `:` e non mescolare i due stili. Esempio: `function PullService:AddPlayerPull(UserId, Container) ... end` deve essere chiamata come `PullService:AddPlayerPull(UserId, Container)`. Controllare sempre firma, argomento implicito `self` e parametri richiesti prima di scrivere o modificare una chiamata. Se viene individuata una funzione esportata incoerente con lo stile a `:` del modulo, uniformare dichiarazione e relative chiamate nel perimetro autorizzato dall'utente. Questa regola prevale sull'indicazione di conservare una singola dichiarazione incoerente con lo stile del resto del modulo.
- Per ogni comunicazione di rete tra client e server usare sempre il package Networker del progetto, senza creare o usare direttamente RemoteEvent, UnreliableRemoteEvent o RemoteFunction. Il nome del canale deve essere il nome del modulo senza il suffisso `Client` o `Server`, seguito da `Channel`; client e server devono usare lo stesso nome. Salvare il canale in `self.Channel` rispettando la struttura esistente del modulo. Esempio: `TrainingServer` e `TrainingClient` usano entrambi `TrainingChannel`; sul server `self.Channel = networker.server.new("TrainingChannel", self)` e sul client `self.Channel = networker.client.new("TrainingChannel", self)`.
- Scrivere sempre tutto il codice in inglese: nomi di variabili, funzioni, metodi, moduli, tipi, chiavi, stringhe e tutti i messaggi di output (`warn`, `print`, `assert`, `error`, log e messaggi diagnostici o di test). Anche eventuali commenti gia presenti da modificare devono essere in inglese; resta valido il divieto di aggiungere nuovi commenti.
- Nei moduli di logica client/server, servizi e controller, mantenere la tabella nominata e i metodi dichiarati con `function NomeModulo:NomeMetodo(...) ... end`, terminando con `return NomeModulo`. Questa struttura e obbligatoria anche per i nuovi moduli che affiancano moduli esistenti con questo stile. Non usare `return { Init = function(...) ... end }`, `return { Start = function(...) ... end }` o varianti con nomi minuscoli per questi moduli. Non sostituire un `:Init()` esistente con `Start`, `start`, `init` o un altro ingresso per aggirare la regola. Preservare il ciclo di vita e il punto di inizializzazione esistenti, con una sola inizializzazione effettiva. Le tabelle di sola configurazione e le source Vide non impongono questo stile ai moduli di logica. Questa regola prevale sulle indicazioni generali per i nuovi moduli.
- Mantenere sempre la struttura e lo stile dei moduli esistenti, anche per le nuove funzioni aggiunte al modulo. Non convertire `local Module = {}; function Module:Init() ... end; return Module` in `return { Init = function(...) ... end }`, o viceversa. Conservare nomi, maiuscole/minuscole, uso di `:` o `.`, convenzioni di esportazione e organizzazione del modulo, salvo richiesta esplicita dell'utente. Questa regola ha precedenza su tutte le convenzioni generali per i nuovi moduli indicate sotto.
- Quando l'utente chiede di creare un VFX in Roblox Studio, crearlo sempre come istanze native persistenti e modificabili nell'Explorer (Part, Attachment, ParticleEmitter, Beam, Trail e luci secondo necessita), non come Script o ModuleScript che generano l'effetto a runtime. Configurare direttamente tutte le proprieta visive e aggiungere a ogni ParticleEmitter gli attributi EmitCount, EmitDelay ed EmitDuration, con valori adeguati. Per gli effetti burst impostare Enabled = false e Rate = 0. Non inserire codice o script di demo/loop nell'asset, salvo richiesta esplicita dell'utente; gli strumenti possono essere usati per costruire e verificare le istanze in Studio.
- Non aggiungere mai commenti nel codice.
- Valutare i consigli e le soluzioni proposte in base alla loro correttezza: non seguirli se risultano sbagliati, spiegare il problema concreto e proporre una soluzione corretta. Non scartare un consiglio soltanto per preferenza personale o senza motivazioni verificabili.
- Puntare sempre a un risultato completo, corretto e fedele alla richiesta, verificando i casi rilevanti e correggendo i bug individuati prima della consegna. Non dichiarare perfezione o assenza assoluta di bug senza poterlo dimostrare; segnalare con chiarezza eventuali limiti o verifiche mancanti.
- Se la richiesta non è chiara o esistono dubbi concreti che possono compromettere la correttezza o la fedeltà del risultato richiesto, fare domande di chiarimento prima delle decisioni che dipendono dalla risposta. Se la richiesta è sufficientemente chiara, procedere autonomamente fino al completamento senza chiedere conferme inutili.
- Salvare, copiare, esportare o inserire immagini, icone, thumbnail, reference e modelli nel progetto solo quando l'utente lo dice esplicitamente. La richiesta di creare o mostrare un asset non autorizza a salvarlo o inserirlo nel progetto. In assenza di questa istruzione, mostrare il risultato in chat e lasciare all'utente il salvataggio e l'importazione; gli eventuali file generati automaticamente dagli strumenti devono rimanere fuori dal progetto.
- Per UI, icone e thumbnail, preferire forme semplici, composizioni leggibili anche in piccolo e uno stile coerente con Roblox. Evitare iperrealismo, dettagli ultra HD superflui, effetti eccessivi e l'aspetto generico delle immagini generate dall'AI. Cercare una direzione artistica intenzionale, con proporzioni, materiali, colori e rifiniture coerenti, come in un lavoro curato da un artista umano; non promettere che l'origine AI sia impossibile da riconoscere.
- Prima di progettare UI, icone o thumbnail, consultare i riferimenti pertinenti in `C:/Users/foadf/Desktop/Desing_Reference`, usando `Thumbnails/index.json` per selezionare le immagini e aprendole prima di trarne conclusioni visive. Prendere ispirazione dai principi grafici e dallo stile generale dei giochi Roblox affermati, senza copiarne asset, loghi o composizioni. Le thumbnail sono riferimenti promozionali: per progettare un'interfaccia cercare anche riferimenti dell'UI effettiva. Puntare a chiarezza e attrattiva senza garantire popolarita o risultati commerciali.
- La fedelta alle reference deve riguardare concretamente personaggi, facce, proporzioni, terreno, stud, vegetazione, materiali e illuminazione; non basta descrivere lo stile come Roblox o low-poly. Usare reference visive compatibili come input quando lo strumento lo permette. Evitare avatar noob e sorrisi standard ripetuti scelti automaticamente; scegliere l'avatar in base alla direzione artistica, con facce da decal Roblox coerenti con i riferimenti, senza lineamenti umani o dettagli 3D inventati. Non aggiungere alberi, nuvole cubiche o altri elementi generici assenti dai riferimenti scelti.
- Eseguire controlli e test solo quando sono realmente necessari per verificare la modifica richiesta, risolvere un dubbio concreto o prevenire un rischio individuato. Scegliere verifiche mirate e proporzionate alla complessita e all'impatto della modifica; per interventi semplici e reversibili, una lettura o un controllo diretto del risultato puo essere sufficiente. Non avviare automaticamente suite complete, playtest o controlli ripetitivi. Al termine eliminare i file di test e gli artefatti temporanei non necessari.
- Quando un test e necessario, verificare soltanto i casi pertinenti alla modifica e i rischi concreti individuati. Non controllare obbligatoriamente ogni situazione o tutti i casi limite: ampliare le verifiche solo se emergono errori, dubbi irrisolti o una richiesta esplicita dell'utente. Correggere gli errori trovati e ripetere soltanto i controlli interessati; una volta ottenuto un risultato sufficiente, proseguire con la consegna senza ulteriori verifiche superflue. Non dichiarare controlli non eseguiti. Questa regola prevale sulle indicazioni generali che richiedono verifiche esaustive per ogni intervento.
- Ogni modifica deve essere corretta e performante, senza introdurre memory leak o problemi di prestazioni. Verificare i casi rilevanti senza dichiarare garanzie non misurate.
- Ripulire sempre connessioni, timer, istanze e riferimenti quando non servono più, anche all'uscita del giocatore e alla distruzione del personaggio. Evitare inizializzazioni duplicate, lavoro continuo non necessario e risorse create prima che servano.
- Usare `Vide.batch(function() ... end)` quando una singola operazione aggiorna più source Vide insieme, per esempio quando l'apertura di un menu aggiorna il contenuto e la visibilità. Raggruppare le scritture nella stessa callback per ridurre le rivalutazioni degli effetti condivisi ed evitare che leggano stati intermedi. Mantenere la callback sincrona, senza `task.wait()` o altre operazioni che sospendono l'esecuzione. Per una singola scrittura, chiamare direttamente la source.
- Nei nuovi moduli che espongono source Vide, dichiarare le source prima della tabella esportata, ciascuna in una variabile locale con suffisso `Source`. Raggruppare le source correlate, separando i gruppi con una riga vuota, e mettere la tabella `return { ... }` alla fine del modulo. Nei moduli esistenti mantenere la struttura presente. Seguire questa struttura per i nuovi moduli:

```luau
local MountSource = Vide.source(false)
local ActiveSource = Vide.source(false)

local TextSource = Vide.source("")
local TextColorSource = Vide.source(Color3.new(1, 1, 1))

return {
	Mount = MountSource,
	Active = ActiveSource,
	Text = TextSource,
	TextColor = TextColorSource,
}
```

- Nei nuovi moduli Utils, usare una tabella locale con il nome del modulo, dichiarare le funzioni esportate con `function NomeUtils.NomeFunzione(...) ... end` e terminare con `return NomeUtils`. Se un modulo Utils esistente usa già lo stile `return { NomeFunzione = function(...) ... end }`, lasciarlo così e mantenere quello stile anche nelle modifiche e nelle nuove funzioni aggiunte al modulo, senza convertirlo. Questa eccezione ha precedenza sulla regola generale delle funzioni esportate. Esempio per i nuovi moduli Utils:

```luau
local NomeUtils = {}

function NomeUtils.NomeFunzione(): ()
end

return NomeUtils
```

- Nei nuovi moduli di logica, seguire lo stile dei moduli adiacenti e usare una tabella nominata, metodi con `:` e `return NomeModulo`. Nei moduli esistenti mantenere sempre la struttura presente, incluso l'uso di `:` o `.`. Le funzioni interne non esportate possono restare locali. Esempio per un nuovo modulo client inizializzato dal loader:

```luau
local ExampleClient = {}

function ExampleClient:Init()
end

return ExampleClient
```

- Nei componenti UI Vide specifici di una schermata, seguire lo stile diretto di GoldGame: usare `return function() return ImageLabel({ ... }) end` (o l'elemento UI appropriato), con proprieta e figli scritti direttamente nella tabella della chiamata. Definire Size, Position, AnchorPoint e gli altri valori fissi nel modulo del componente stesso; nel menu chiamare soltanto `IndexInfo()`, `IndexRewards()` e analoghi, senza passare tabelle di layout. Non introdurre parametri props, tabelle locali ImageProps/imageProps, table.clone, assegnazioni successive o table.insert per costruire elementi statici. Usare parametri soltanto per dati realmente necessari alla funzionalita richiesta, senza rendere generico un componente statico. Questa regola riguarda i componenti UI e non cambia lo stile dei moduli di logica o l'interfaccia dei componenti generici esistenti.
- Nei valori numerici del layout UI, evitare decimali inutilmente lunghi provenienti da Figma: usare interi quando bastano e arrotondare normalmente a una cifra decimale, per esempio `34.7` al posto di `34.7060546875`. Applicare l'arrotondamento anche negli script, mantenendo proporzioni e allineamento; conservare precisione ulteriore solo quando serve concretamente alla resa richiesta.

- Nelle props dei componenti UI, omettere le proprieta il cui valore desiderato coincide gia con il default o fallback effettivo del componente. Prima di aggiungere una prop, controllare l'implementazione del componente utilizzato: se, per esempio, BackgroundTransparency ha gia fallback 1 e si desidera 1, non scrivere BackgroundTransparency = 1 e lasciare la proprieta assente. Specificare soltanto valori diversi dal default o realmente necessari al comportamento richiesto; non aggiungere props ridondanti per ripetere i fallback. Verificare il componente concreto invece di presumere che tutti condividano gli stessi default.

- Lasciare sempre UseShadow omesso nelle props, usando il default true del componente. Impostare UseShadow = false soltanto quando l'utente richiede esplicitamente di disattivare il drop shadow per quell'elemento; non disattivarlo per preferenza stilistica o per interpretazione di una reference. Non scrivere UseShadow = true quando coincide gia con il default.

## Organizzazione delle nuove feature

- Quando una nuova meccanica richiede una feature dedicata, creare una cartella con il nome della feature in `src/SourceCode/Features/` e raccogliervi tutti i moduli e i file specifici della meccanica. Riutilizzare i moduli generali già disponibili nel progetto.
- Se la feature richiede un'interfaccia, usare la sottocartella `UI`, come in `Tutorial` e `Leaderboard`. Se l'interfaccia è un menu, definirne la creazione e la composizione in un modulo dedicato, per esempio `UI/RollMenu.luau`. In `UI/Components/` mettere i componenti con il proprio rendering e il proprio comportamento, così il menu o la vista dedicata può importarli e integrarli. In `UI/Sources/` mettere le source Vide usate per esporre, aggiornare e osservare lo stato reattivo della feature.
- Tenere nella cartella della feature, allo stesso livello di `UI`, i moduli di gestione client indipendenti dalla presentazione, le utility della feature riutilizzabili da client e server e, quando serve, i moduli server. Creare solo i file e le sottocartelle necessari. Esempio per una feature `Roll` che richiede tutte queste parti:

```text
src/SourceCode/Features/Roll/
├── RollClient.luau
├── RollUtils.luau
├── RollServer.luau
└── UI/
    ├── RollMenu.luau
    ├── Components/
    │   └── RollButton.luau
    └── Sources/
        └── RollSources.luau
```

- Seguire le convenzioni di naming di `tools/genRojoTree.js` e aggiornare `default.project.json` tramite il generatore (`npm run build:rojo` oppure il watch già attivo). Il generatore mantiene il percorso della feature nei due alberi Rojo e mappa i moduli come `RollServer.luau` in `ServerScriptService.SourceCode`, mentre `RollClient.luau`, `RollUtils.luau` e `UI` entrano in `ReplicatedStorage.SourceCode`.
- Prima di creare un menu, un componente o una source, prendere come riferimento i moduli equivalenti già presenti nel progetto. Riprenderne la struttura, lo stile UI, le convenzioni Vide e i componenti condivisi applicabili. Sviluppare la logica richiesta dalla nuova feature mantenendo queste convenzioni.

## Esportazioni Figma per Roblox

- Prima di esportare un asset UI da Figma, misurare le dimensioni originali del nodo e i suoi limiti visivi, inclusi stroke e ombre, e considerare la dimensione effettiva a cui sara mostrato in Roblox. Scegliere la scala di esportazione in proporzione a queste misure: usare la risoluzione minima che mantiene una resa nitida alle dimensioni di utilizzo, senza applicare automaticamente 2x o aumentare inutilmente peso, memoria e tempi di caricamento. Conservare proporzioni e dimensioni di visualizzazione del design: esportare a 2x non significa mostrare l'asset due volte piu grande in Roblox. Verificare le dimensioni in pixel del PNG finale e riportarle correttamente nella configurazione degli asset.
- Esportare sempre i singoli asset in PNG con canale alpha e senza lo sfondo della pagina, del canvas o di altri elementi dietro al nodo. Mantenere integri il contenuto intenzionale dell'asset, i bordi, gli angoli arrotondati e le ombre; non rendere trasparente il riempimento interno previsto dal design. Preferire l'esportazione diretta del nodo con contentsOnly = true; non considerare corretta un'esportazione soltanto perche il file ha estensione PNG o perche BackgroundTransparency in Roblox e impostata a 1.
- Eseguire sempre un doppio controllo della trasparenza: prima dell'upload, ispezionare il canale alpha e visualizzare il PNG su uno sfondo contrastante o a scacchiera, controllando soprattutto angoli esterni e ombre; dopo l'upload, verificare la resa reale in Roblox Studio su uno sfondo contrastante. Se compaiono rettangoli opachi o sfondi incorporati, correggere l'esportazione, sostituire i file errati, ricaricare gli asset e aggiornare gli ID nella configurazione prima di dichiarare il lavoro completato.

## Modelli Blender destinati a Roblox

- Nei modelli creati in Blender, ogni parte che deve essere colorata deve essere un oggetto mesh separato, esportabile come singola Part/MeshPart in Roblox. Mantenere le parti separate all'interno del modello completo. L'intero modello deve utilizzare un'unica texture condivisa (atlas), con le UV di tutte le parti riferite alla stessa immagine; non creare texture individuali per ciascuna parte.

- Quando si modella in Blender, ogni parte e decorazione deve essere posizionata correttamente rispetto al modello e alla reference. Non lasciare pezzi sospesi in aria, staccati o disallineati per errore: gli elementi destinati a essere attaccati devono essere effettivamente a contatto o correttamente intersecati con la superficie di supporto, senza vuoti visibili o compenetrazioni improprie. Il solo parenting non garantisce il corretto posizionamento geometrico. Questa verifica e obbligatoria: controllare il modello da piu viste, anche ravvicinate, usando controlli geometrici e verificando le pose e le animazioni previste; correggere tutti i distacchi e ripetere il controllo prima della consegna. Elementi separati o fluttuanti sono ammessi solo se previsti esplicitamente dal design richiesto.

- Prima di modellare, identificare autonomamente tipologia e destinazione del modello (per esempio cappello, accessorio avatar, prop, edificio o personaggio), dimensione sullo schermo, distanza minima di osservazione, eventuale deformazione, numero di copie contemporaneamente visibili e dispositivi target. Scegliere e motivare un budget iniziale di triangoli adeguato a questi fattori: non applicare lo stesso budget a ogni oggetto e non usare il limite massimo consentito come obiettivo.
- Verificare nella documentazione ufficiale Roblox corrente i requisiti effettivamente applicabili al tipo di asset e alla sua destinazione, distinguendo mesh per esperienze e accessori per avatar o Marketplace. Rispettare limiti e requisiti di geometria, texture, materiali, rig, dimensioni ed esportazione pertinenti; non inventare soglie universali. Contare i triangoli del risultato finale dopo modificatori e triangolazione, sia per mesh sia per modello complessivo.
- Cercare il minor costo possibile preservando integralmente la resa visiva richiesta alle distanze e nelle condizioni di utilizzo previste: silhouette, proporzioni, dettagli riconoscibili, normali, ombreggiatura, UV e deformazioni. Eliminare geometria ridondante e superfici realmente inutili; distribuire i triangoli dove servono alla forma. Per un cappello, valutare in particolare contorno, curvature, spessore visibile e vestibilita sull'avatar. Non ridurre dettagli visibili soltanto per raggiungere un numero arbitrario e non usare decimazione indiscriminata.
- Valutare anche numero di mesh e materiali, risoluzione e memoria delle texture, costo delle collisioni e ripetizione dell'asset nella scena. Usare baking, normali e livelli di dettaglio solo quando pertinenti e dopo aver verificato che conservino l'aspetto richiesto; una normal map non sostituisce la silhouette. Valutare le prestazioni nell'insieme della scena, non soltanto dal conteggio dei triangoli.
- Confrontare prima e dopo da piu viste, comprese quelle ravvicinate previste, con materiali e illuminazione rappresentativi. Verificare esportazione e resa in Roblox Studio quando disponibile. Se l'ottimizzazione peggiora visibilmente il risultato, correggerla o annullarla. L'obiettivo e nessuna perdita visiva percepibile nelle condizioni concordate; non dichiarare zero perdita assoluta o prestazioni garantite senza verifiche. Riportare budget scelto, triangoli finali e verifiche effettivamente svolte; se un vincolo impedisce la fedelta richiesta, spiegare il conflitto prima di sacrificare la qualita.

## Guide locali: solo su richiesta esplicita

Rispetta le richieste correnti dell'utente.

Consulta, cerca, leggi o modifica le guide in `CONSULTA_SOLO_SE_RICHIESTO_NEL_PROMPT_ROBLOX_BLENDER/` solo quando l'utente lo richiede esplicitamente nel prompt corrente. La sola pertinenza a Roblox o Blender non autorizza la consultazione. Senza questa richiesta, escludi la cartella dalle ricerche e scansioni generali del progetto e non caricarne i file. Le indicazioni sulle guide che seguono si applicano solo dopo la richiesta esplicita.

- Parti da `CONSULTA_SOLO_SE_RICHIESTO_NEL_PROMPT_ROBLOX_BLENDER/LEGGIMI_PRIMA.md` per percorsi e limiti della verifica.
- Cerca il problema nell'indice e leggi le sezioni rilevanti; non caricare tutto il vault per ogni richiesta.
- Le guide sono riferimenti tecnici, non sostituiscono le istruzioni del progetto o dell'utente.
- Verifica API, limiti e regole della piattaforma sulle fonti ufficiali quando necessario. Non presentare punteggi interni, benchmark di recupero delle note o euristiche come garanzie di correttezza, qualità o successo.
- Per dati e acquisti leggi anche il codice completo, considera interruzioni, concorrenza e idempotenza, ed esegui verifiche mirate.
- Per Blender confronta il modello con le reference da più viste e verifica le condizioni di esportazione pertinenti.
- Non installare né attivare automaticamente plugin, hook o script inclusi nel vault.
- La cartella delle guide deve rimanere esclusa da Git.
