# FALLEN — Eight Wishes, One Throne

**Opening film treatment · English · 72 seconds · 16:9 · 24 fps**

Before the throne appears, eight ordinary gestures share one rhythm. A string vibrates. A thread trembles. A page lifts. The same force that draws the eight together pulls their shadows free. Their first opponents know every move they make.

## Start here

1. In [Adobe Firefly](https://firefly.adobe.com/), choose **Video → Generate video → Seedance 2.0 → References → Media**. For a first pass, try Seedance 2.0 Fast. Test **11 — The host** first to establish the king, then **12 — Eight rise** to check the hardest shot before spending time on the other clips.
2. Open the numbered folder in `Shots`. Upload only its images, in filename order. Match the thumbnails with the @Image numbers in that folder's `Prompt.txt`. If pasted references appear as plain text, type @ and select the corresponding media tag. Numbers restart for each clip. Use Media so the character sheets are visual guides, never the opening frame.
3. Choose landscape 16:9 and the duration listed for the clip. Turn off generated audio. Paste the contents of **Prompt.txt**. Each file already includes the style direction. The guide below prints that direction once to save space.
4. Assemble clips 01–12 in order. Add the four-second title in the editor. Use the actual game logo in `Edit`. Put the two voices on separate tracks and retime the supplied English SRT to the final performances. Keep the existing game audio and video files untouched while editing.
5. Check the total duration of 01:12. For the project, keep a 16:9 master with a 1280 × 720 preview. Leave the lower-right corner clear for the Godot skip hint and allow for the game's fade to the title screen. The current player reads `assets/Scene/opening.ogv`.

**Reference handling.** The package contains local copies of original artwork. Choosing a cloud model sends selected references to its provider when you submit them. No generated footage or recorded voices are included.

**Model guidance.** [Adobe's Seedance guide](https://helpx.adobe.com/il_en/firefly/web/work-with-audio-and-video/work-with-video/generate-videos-using-seedance.html) covers the Media tab, tags and 4–15 second clip lengths. [ByteDance's reference guide](https://seed.bytedance.com/en/blog/seedance-2-0-official-launch) describes multi-shot generation and the nine-image input limit. Eight different heroes in motion may still require multiple passes.

## English voice script

Narrator • An old storyteller addressing one listener beside a dying fire. Speak quietly and clearly, let the silences carry the legend. Let “eight” sound like a discovery. Fall to a whisper for the last two lines.

The First Fallen • Low, unhurried and almost hospitable. A king greeting guests he has expected for centuries. Give “Come” a full beat of silence before “Take my place.” No growl or theatrical shouting.

Pronunciation • Claimants = KLAY-mənts. Fallen = FAW-lən. Record each voice separately. Leave the spaces between lines empty. The timestamps below are editorial targets, not timings derived from recorded speech.

| Time | Voice | Line |
|---|---|---|
| 00:01–00:05.4 | Narrator | Before the first king, there was a throne. |
| 00:07–00:10.8 | Narrator | They say it hears a single wish… |
| 00:11.5–00:15.7 | Narrator | the one you dare not speak aloud. |
| 00:17–00:19.7 | Narrator | Once in an age, |
| 00:20.3–00:24 | Narrator | the throne seeks an heir. |
| 00:26.1–00:29.8 | Narrator | This time, it heard eight. |
| 00:31.5–00:35.6 | Narrator | And the first to answer its call… |
| 00:36–00:39.6 | Narrator | were their own shadows. |
| 00:46.3–00:49.5 | Narrator | At last, the shadows knelt. |
| 00:50–00:52 | Narrator | But to whom? |
| 00:52.6–00:56 | Narrator | The First Fallen. |
| 00:56.8–00:59.5 | The First Fallen | Welcome, Claimants. |
| 01:00.6–01:03.3 | The First Fallen | Come. Take my place. |
| 01:04.3–01:05.7 | Narrator | Eight rose. |
| 01:06–01:08 | Narrator | Only one would sit. |

## Edit and sound cues

| Time | Picture | Sound direction |
|---|---|---|
| 00:00–00:20 | Everyday life, two people per clip. Kemet gets a moment of stillness in the tank. | Start with one dry plucked guitar string. Let the loom, wrapping cloth, closing book, glass and coffee cup quietly take up its rhythm. Thin the sound to a single bubble. |
| 00:20–00:26 | The throne comes down. | A low chain strain replaces the guitar note. A single metallic impact opens the other world. |
| 00:26–00:46 | Eight fights, one clear attack per hero. | A 96 BPM action section gives each 2.5-second shot four beats. Pair the chair clang with a low drum, then let the case, baton, cloth snap, flame, claws and staff carry the beat. Leave the last six seconds free of narration. |
| 00:46–00:52 | Defeated shadows kneel. The eight turn. | Cut percussion on the staff strike. Pull the sound of ash toward the center. |
| 00:52–01:00 | The First Fallen welcomes his challengers. | A small metal click from his gauntlet. Bring the king's voice close. Let it continue over the next cut. |
| 01:00–01:08 | The eight jump toward the seated king. | Let the word “place” trigger takeoff. Stretch the sound of a single breath. The storyteller returns for the last two lines. |
| 01:08–01:12 | FALLEN. | One restrained title impact. The opening guitar note finally resolves. Let the resonance decay into the in-game fade. |

## Visual continuity

Use the character sheets for battle outfits and weapon geometry. The home scenes use the quieter prologue designs. Preserve the visual language of the game's illustrated story panels. Avoid a 3D trailer look. The king wears his first-phase armor throughout. Save his transformation for the campaign.

The eight are rivals answering the same challenge. They share one instant of purpose here. Leave the outcome unresolved. The kneeling shadows and the simultaneous attack are new opening imagery, not a promise of an eight-player game mode.

**Left-to-right order for the two wide shots** — Aron, Rin, Muslan, Mike, Om Hami, Butler, Kemet and Sunkibo. Check the faces against `Edit/Cast.png`. The group is seen from behind. Mike carries a folded metal chair. The towering throne is a separate object.

## Common direction

Append this paragraph to every clip prompt if working from this page. In the ZIP it is already attached.

> Original FALLEN opening, 16:9 widescreen. Hand-drawn 2D action anime with fine ink edges, two-tone cel shadows, painterly skies and sharp rim light. Animate real body mechanics, cloth and depth. Preserve the supplied characters' faces, skin tones, clothes and weapon shapes. Model sheets show different views of one person each. Keep labels, swatches, panel borders, words, UI and logos out of the picture. No dialogue, music or captions.

## Shot prompts

### 01 · The first note · 00:00–00:05 · 5s

@Image1 = Muslan home · @Image2 = Rin home

Two equal shots in separate worlds. 0–2.5s. In the warm seaside gathering of @Image1, Muslan plucks a single guitar string. Friends lean in, ocean light trembles on the wood. Track down to a tight shot of the vibrating string.

2.5–5s. Hard match cut on that diagonal line to a taut golden thread on Rin's wooden loom in @Image2. She draws the shuttle through, smiling to herself. Keep her black hijab secure. The thread trembles once after her fingers stop. End close on her hand.

### 02 · Hands at work · 00:05–00:10 · 5s

@Image1 = Aron home · @Image2 = Mike home

Two quiet shots, separate rooms. 0–2.5s. At dawn in @Image1, Aron sits on his bed, tightens a white boxing wrap and flexes his fingers. His glasses catch a narrow bar of sunlight. Keep the posters softly out of focus.

2.5–5s. Match cut to Mike's hand in the late-night study of @Image2. Wearing his dark short-sleeved button-up and rectangular glasses, he closes a thick finished thesis and leans back with a relieved grin. One loose page starts to lift. No readable writing.

### 03 · The last quiet hour · 00:10–00:15 · 5s

@Image1 = Butler home · @Image2 = Om Hami home

Two distinct locations. 0–2.5s. In the amber bar of @Image1, Butler finishes a precise pour, white towel over one forearm, calm and immaculate. Push into a ripple on the surface of the drink.

2.5–5s. Match the ripple to a cup of black coffee at the wooden night watch post in @Image2. Om Hami relaxes in his backwards cap, baton within reach. A moth circles the lantern. The steam above his coffee bends toward the sky while the trees stand still.

### 04 · Above and below · 00:15–00:20 · 5s

@Image1 = Sunkibo home · @Image2 = Kemet home

0–2.5s. In @Image1, Sunkibo naps on a peach branch high above the clouds. His curled tail sways, his gold headband glints. A fallen blossom stops halfway down and floats UP.

2.5–5s. Cut to a rising air bubble in the green containment tank of @Image2. Tight close-up of Kemet's face, eyes peacefully closed, dark hair suspended in liquid. A thin red vertical reflection crosses the curved glass. His eyes open on the last beat. Keep the framing on his face, no breakout yet.

### 05 · The throne descends · 00:20–00:26 · 6s

@Image1 = Sky · @Image2 = Moon · @Image3 = Throne · @Image4 = Arena

Use @Image1 for the crimson vortex above a neighborhood, @Image2 for the blood moon and hanging chains, @Image3 for the throne design, @Image4 for the floating stone arena. No hero or ruler in this shot. 

0–2s. Tilt straight up from roof tiles carried skyward. A hairline of crimson in the clouds tears open like a great eye.

2–4.5s. A single monumental, apparently empty, iron throne draped in torn red cloth descends through the opening on taut chains. Its shadow races over the roofs. The moon locks directly behind its crown.

4.5–6s. Follow one falling chain down into the other world. It hits a floating stone platform. The resulting black ink wave sweeps across the lens. Keep the throne physically rigid and the cloth moving in the downdraft.

### 06 · Fists and iron · 00:26–00:31 · 5s

@Image1 = Aron · @Image2 = Mike · @Image3 = Arena

Use @Image3 for the broken stone arena and violet void. Two separate action cuts, one hero and one enemy per cut. Each foe is the fighter's own detached shadow, matte black, faceless, edged in thin red smoke.

0–2.5s. Aron's shadow peels up from the stones. Aron from @Image1 dips under its hook, plants his lead foot and drives a cyan-lit boxing glove upward through its jaw. His glasses stay on. Two frames of stillness at contact.

2.5–5s. Cut on impact to Mike from @Image2. He grips ONE folded metal chair with both hands and swings through his shadow's guard with a full hip turn. A ring of sparks follows the chair. Black fragments fall toward the throne.

### 07 · One beat, two worlds · 00:31–00:36 · 5s

@Image1 = Muslan · @Image2 = Om Hami · @Image3 = Arena

In the floating ruins of @Image3, violet shadows and red moonlight. Two separate fighters in successive shots. Each attacks a different featureless pitch-black human silhouette with a smoky red outline.

0–2.5s. Muslan from @Image1 catches a blow on the broad flat side of his dark blue rigid guitar case, braces, and rams the case forward like a shield. A visible vibration travels down its edge. No readable case branding.

2.5–5s. Match the case edge to the wooden baton of Om Hami from @Image2. Backwards cap, navy shirt, shorts and slides. He sidesteps a lunging shadow, hooks its ankle with the baton and sweeps its feet out. Low camera follows the rotation. Keep the baton short and wooden.

### 08 · Two ribbons · 00:36–00:41 · 5s

@Image1 = Rin · @Image2 = Butler · @Image3 = Rin dash · @Image4 = Arena

Same floating arena as @Image4. Two separate hero shots. One pitch-black faceless enemy outlined in red per shot.

0–2.5s. Track Rin from @Image1 in profile as she sprints beneath an outstretched shadow arm, following the running pose in @Image3. One continuous red-gold ribbon of starlight spirals off her sleeve, loops around the foe and flings it sideways. Her black hijab stays securely wrapped. Use the sprite strip only as a movement guide.

2.5–5s. Match the ribbon arc to Butler's white service towel in @Image2. He pivots on a polished shoe, snaps the towel in a precise flaming crescent through his own shadow, then straightens his black waistcoat as sparks fall. Maintain clear separation between the two costumes.

### 09 · Claws and gold · 00:41–00:46 · 5s

@Image1 = Kemet · @Image2 = Sunkibo · @Image3 = Arena

Use @Image3 for the floating arena. Two distinct attacks against two separate faceless black silhouettes edged in red mist. 

0–2.5s. Kemet from @Image1, grey hoodie, ripped blue jeans, metal hand claws, slides under a shadow's reach. A low rising claw slash draws three parallel sparks across the black smoke. Keep his hands attached to his arms.

2.5–5s. Sunkibo from @Image2 rotates over his planted golden staff, his single tail following his hips. He lands a downward staff strike that drives his shadow into the stone. Stop on the instant his staff touches the ground. The shadow flattens into a black pool, then forms the outline of a kneeling figure.

### 10 · The bow · 00:46–00:52 · 6s

@Image1 = Aron · @Image2 = Rin · @Image3 = Muslan · @Image4 = Mike · @Image5 = Om Hami · @Image6 = Butler · @Image7 = Kemet · @Image8 = Sunkibo · @Image9 = King court

Use this fixed left-to-right order for the eight different heroes. @Image1 Aron, @Image2 Rin, @Image3 Muslan, @Image4 Mike, @Image5 Om Hami, @Image6 Butler, @Image7 Kemet, @Image8 Sunkibo. @Image9 supplies ONLY the causeway, torches, blood moon and Gothic architecture. Replace its lone foreground figure with the eight heroes. 

0–2s. Tight low angle on a defeated, featureless black shadow gathering itself from liquid ink. It sinks to one knee, facing away from the camera. Other shadows bow in the mist beyond it.

2–6s. The black forms dissolve into a single dark trail. Crane up behind the eight standing heroes as their heads turn to follow it. Hold a wide rear view. Exactly eight distinct backs, four on each side of an open center aisle. At the far end a huge seated shape is still concealed in smoke. The heroes stay on their feet. No other standing figures. Keep this final composition for the cut back.

### 11 · The host · 00:52–01:00 · 8s

@Image1 = King model · @Image2 = King face · @Image3 = Throne · @Image4 = King court

One character only. The First Fallen in his original armored form. @Image1 controls the weathered plate armor, fur mantle, torn red cloth and greatsword. @Image2 controls the angular grey face, long silver hair, jagged crown and ember eyes. @Image3 defines the iron throne. @Image4 supplies the distant crimson sky and towering architecture only.

0–3s. From below the steps, make a measured push through parting ash. Reveal him already seated deep in the throne. One elbow rests on the armrest, his cheek resting against two armored knuckles. His greatsword rests point down beside the seat.

3–5s. His eyes kindle red. The slightest lift of his chin acknowledges the arrivals. 

5–8s. His free hand turns palm up and two fingers curl toward himself ONCE, an almost courteous invitation to attack. Keep his mouth in shadow for dubbed dialogue. End tight on his hand. His armor and face stay unchanged. He remains seated throughout.

### 12 · Eight rise · 01:00–01:08 · 8s

@Image1 = Aron · @Image2 = Rin · @Image3 = Muslan · @Image4 = Mike · @Image5 = Om Hami · @Image6 = Butler · @Image7 = Kemet · @Image8 = Sunkibo · @Image9 = King court

One continuous rear wide shot, fixed central vanishing point. Exactly eight full-body heroes visible across the bridge in this left-to-right order. @Image1 Aron in black with boxing gloves, @Image2 Rin in a black hijab and red jacket, @Image3 Muslan carrying a blue guitar case, @Image4 Mike with a folded chair, @Image5 Om Hami in a backwards cap with a wooden baton, @Image6 Butler in a waistcoat with a fiery towel, @Image7 Kemet in a grey hoodie with metal claws, @Image8 Sunkibo with one tail and a golden staff. Use @Image9 for the Gothic bridge, moon and scale only. Replace the foreground silhouette with these eight. Far ahead, the single crowned king remains seated on his throne in silhouette, glowing eyes visible.

0–3s. All eight lower their centers of gravity as a gust pulls their clothes forward. The stones fracture under their feet.

3–4s. All eight push off the bridge at the same instant, driving FORWARD toward the throne, away from the camera. Follow low from behind.

4–8s. Extreme slow motion. Maintain the unbroken left-to-right order, four on either side of the king. Different believable airborne attack poses with separated silhouettes, knees bent and fabric trailing behind. The outer fighters arc higher to frame the moon. Drift forward with them. Finish hovering at the instant before impact with the king still centered and seated. Never show the hit or a winner.

### 13 · Title · 01:08–01:12 · Editor only

Cut from the suspended attack to a two-frame white flash at 01:08. On the next frame, place the original transparent `Edit/Logo.png` at the center of a near-black frame with a faint red afterglow. Keep its aspect ratio and let it settle from 104% to 100% over eight frames. Hold through 01:12. Let the existing Godot fade take over. Do not ask a generator to spell the title. “Eight Wishes, One Throne” is the working name of this film only.

## Rescue plan for the final jump

If clip 12 swaps faces, duplicates a hero or loses a weapon, generate the following three 8-second passes in parallel timeline positions. They replace clip 12 and add no time to the film. Start all three at 01:00. Use the center plate as the base. Isolate the four figures in each wing using tracked masks in the editor. Keep each group on its own side, match takeoff on the same frame and keep the seated king visible through the gap. If the wings resist a clean composite, cut from left to right on the beat and finish on a single checked wide frame of all eight.

The backup folders use the same common direction and independent @Image numbering.

### 12A Left

@Image1 = Aron · @Image2 = Rin · @Image3 = Muslan · @Image4 = Mike · @Image5 = King court

Shoot ONLY the left wing of a charge. Four characters seen from behind, left to right, @Image1 Aron with boxing gloves, @Image2 Rin wearing her black hijab and red jacket, @Image3 Muslan with the rigid blue guitar case, @Image4 Mike raising a folding chair. @Image5 is the reference for the ruined bridge and red moon. No lone silhouette. Keep the destination outside the upper right edge. 0–3s crouch, 3–4s launch together with the legs extending, 4–8s very slow motion as they arc from the lower left toward the upper right. Track behind, all four separate. Leave clear dark mist on the right. No text.

### 12B Right

@Image1 = Om Hami · @Image2 = Butler · @Image3 = Kemet · @Image4 = Sunkibo · @Image5 = King court

Shoot ONLY the right wing of a charge. Four characters seen from behind, left to right, @Image1 Om Hami with his wooden baton, @Image2 Butler with a white towel on fire, @Image3 Kemet with steel claws, @Image4 Sunkibo with his tail and gold staff. @Image5 sets the same ruined bridge and red moon. No lone silhouette. Keep the destination outside the upper left edge. 0–3s crouch, 3–4s launch together with the legs extending, 4–8s very slow motion as they arc from the lower right toward the upper left. Track behind, all four separate. Leave clear dark mist on the left. No text.

### 12C Center

@Image1 = King court · @Image2 = Throne · @Image3 = King model

Locked low wide angle along the central aisle of the broken bridge from @Image1. The throne in @Image2 sits at its far end. One still figure from @Image3, crowned, armored, long silver hair and glowing red eyes, is already seated there in silhouette, one elbow resting on an armrest. Keep him small and centered beneath the blood moon. No foreground people. Over eight seconds, a little dust blows inward and the long red banners move gently. Keep both sides dark to allow the two wings of the attack to be composited later.

## Original asset index

Paths starting with A:/ point to the supplied character folder. Other paths are relative to the FALLEN project. Each shot folder contains the original image bytes under short numbered filenames.

| Reference | Original file |
|---|---|
| Aron | `A:/Game/asset character fallen/Aron.jpeg` |
| Aron home | `assets/Scene/aron_story/aron_prologue_01.jpg` |
| Rin | `A:/Game/asset character fallen/Rin.jpeg` |
| Rin home | `assets/Scene/rin_story/rin_prologue_01.jpg` |
| Muslan | `A:/Game/asset character fallen/Muslan.jpeg` |
| Muslan home | `assets/Scene/muslan_story/muslan_prologue_01.jpg` |
| Mike | `A:/Game/asset character fallen/Mike.jpeg` |
| Mike home | `assets/Scene/mike_story/mike_prologue_01.jpg` |
| Om Hami | `A:/Game/asset character fallen/Om Hami.jpeg` |
| Om Hami home | `assets/Scene/om_hami_story/om_hami_prologue_01.jpg` |
| Butler | `A:/Game/asset character fallen/Butler.jpeg` |
| Butler home | `assets/Scene/butler_story/butler_prologue_01.jpg` |
| Kemet | `A:/Game/asset character fallen/Kemet.jpeg` |
| Kemet home | `assets/Scene/kemet_story/kemet_prologue_01.jpg` |
| Sunkibo | `A:/Game/asset character fallen/Sunkibo.png` |
| Sunkibo home | `assets/Scene/sunkibo_story/sunkibo_prologue_01.jpg` |
| Rin dash | `A:/Game/asset character fallen/Hijab Hero’s Neon Dash Sprite Sheet.png` |
| King model | `A:/Game/asset character fallen/First fallen phase 1.jpg` |
| King face | `A:/Game/asset character fallen/Chara select First fallen phase 1.jpg` |
| King court | `assets/Scene/facing_the_fallen/facing_the_fallen_intro.png` |
| Moon | `assets/Scene/cerita_fallen/cutscene 2.jpg` |
| Throne | `assets/Scene/cerita_fallen/cutscene 3.jpg` |
| Arena | `assets/Scene/cerita_fallen/cutscene 6.jpg` |
| Sky | `assets/Scene/om_hami_story/om_hami_prologue_03.jpg` |
| Cast | `assets/Scene/cerita_fallen/cutscene 9.png` |
| Logo | `assets/ui/stages/logo_fallen.png` |
