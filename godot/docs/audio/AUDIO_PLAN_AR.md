# Last Shift Below — خطة الصوت والحوار

هذا الدليل بالعربية، أما نصوص المقاطع فهي **بالإنجليزي كما هي في كود اللعبة** حتى تبقى مطابقة للترجمة الحالية.
الملف الآلي الكامل هو `godot/docs/audio/audio_manifest.json`.

## الملخص

- موجود حاليًا: **55 ملف OGG** للمؤثرات والأجواء، كلها موجودة ومطابقة لـ `Sfx.gd`.
- تم تركيب دبلجة/رواية: **386 ملف OGG أساسيًا** (387 مواضع ظهور)، إضافة إلى **9** روايات journal اختيارية.
- ملفات OGG الأساسية في `assets/audio/voice/`، والاختيارية في `assets/audio/voice_optional/`، ولكل ملف `.import`.
- نسخ MP3 الماستر موجودة داخل الأرشيف المرفوع فقط، وليست أصول تشغيل مكررة في المشروع.
- `Sfx.play_dialogue` يربط النصوص بـ`VoiceCatalogue.gd`؛ نظام TTS أصبح fallback فقط.
- لا توجد موسيقى في المشروع حاليًا (`Sfx.gd` يصرّح بذلك).
- `radio` و`whisper` و`choir_*` مؤثرات مخلقة، وليست تسجيلات شخصيات.
- النموذج الافتراضي لأي توليد جديد هو **`s3-pro-free`**؛ لم يُنفّذ طلب توليد جديد أثناء هذا التركيب.

## حالة التحقق

- تم التحقق من **395/395 ملف OGG** بمطابقة البايتات مع الأرشيف، وفحص بنية **395/395** من نسخ MP3 داخل الأرشيف بـ Mutagen (ليست full decode).
- تم التحقق من **395** ملف `.import` وUID بدون تكرار، ومن **395** إدخالًا في كتالوج الحوار.
- نجح parsing لجميع ملفات GDScript، ولم تُضف نتائج جديدة إلى المحلل المستاتي مقارنة بأصل الفرع.
- نجح استيراد Godot 4.4.1 واختبار التشغيل الفعلي: **529 فحصًا صوتيًا و229 فحص واجهة، بدون أخطاء**، وتحميل **395/395** ملف OGG.
- تم التحقق من الإشارة الصوتية غير الصفرية عبر PulseAudio monitor؛ هذا لا يحل محل الاستماع البشري أو اختبار جودة الصوت على جهاز فيزيائي.
- التفاصيل وحدود التحقق في `godot/docs/audio/runtime_verification_report.md` و`godot/docs/audio/voice_installation_validation.json`.

## كيف تقرأ المانيفست

كل مقطع له `id` و`file` مقترحة تحت `res://assets/audio/voice/`، ونصه الإنجليزي، ومتكلمه، وصوت الشخصية، ومصدر GDScript.
البدائل الديناميكية (أرقام العدّاد، صعوبة Ragpicker، وأبواب Dot المزيفة) مكتوبة كملفات concrete منفصلة.
أسطر الواجهة وأوامر التحكم ورسائل الـ toast والـ objectives ليست دبلجة؛ قوائمها في `ui_only_not_voiced`.

## أصوات الشخصيات واتجاه الأداء

| الصوت | الوصف العربي | اتجاه التسجيل |
|---|---|---|
| Narrator / السارد | سارد سينمائي هادئ ومحايد، إيقاعه محسوب ومسافات بين الجمل واضحة. يقرأ وصف المشاهد والملاحظات المكتوبة دون مبالغة تمثيلية. | Restrained cinematic narration; intimate, calm, precise, with room for pauses. |
| Morrow / مورو | رجل بالغ، صوت منخفض–متوسط دافئ ومتهالك قليلاً، مع سخرية جافة وضحك قصير. قريب من الميكروفون ومعبّر بدون صراخ. | Tired adult man, low-mid warm baritone, dry humor, close and controlled; weary but never caricatured. |
| Dot / دوت | مشغّلة إرسال أنثوية، صوتها واضح ودافئ وسريع قليلاً، مهني ومهتم. في الراديو فلتر خفيف، وفي مشاهد المكتب صوت جاف وقريب. | Warm, clear female dispatcher; brisk professional cadence and concern under pressure. Light radio band-pass only for field radio. |
| Vale / فايل | رجل بالغ بأسلوب مهذّب ومتحكم، هادئ وسلطة باردة ثم ندم متعب. لا يرفع صوته إلا عند الحاجة. | Polished, controlled male voice; calm authority and paternal coldness giving way to regret. |
| Undertone / الأنيدرون | كائن جماعي وليس وحشًا يتحدث بصوت واحد فقط: همسات وطبقات أصوات منخفضة متداخلة، مع جمل قصيرة واضحة أحيانًا. | Collective nonhuman presence; layered whispers and low resonance, slow and overlapping, with occasional single intelligible lines. |
| Elly / إيلي | صوت طفلة صغير وحساس ومرتبك أحيانًا، قريب وبنبرة صادقة. التسجيلات القديمة تُخفف وتُشَوَّش قليلًا دون تحطيم وضوحها. | Young girl, bright and fragile, close and honest; lightly aged tape texture for recordings. |
| Radio / الراديو | مذيع إعلانات بلدية مرح ومتفائل بشكل مصطنع، بصوت راديو ضيق النطاق مع لمسة دعاية مبهرة. | Cheerful municipal advertiser; band-limited radio, bright and slightly artificial. |
| Municipal recording / تسجيل بلدي | صوت بلدي مسجل بثبات وروتين، رسمي وجاف، ينقل أوامر Order 14 دون حماس. | Flat bureaucratic recording; formal, dry, procedural, with subtle tape hiss. |
| Unknown echo / صدى غير محدد | صوت صدى قديم غير معرف في الكود؛ همس/تسجيل متآكل وقريب. لا تفترضه Dot أو Elly إلا إذا حدد المخرج. | Unidentified degraded archive echo; intimate, broken, tape-worn. Casting must be decided by the director. |
| False Dot / دوت مزيفة | تقليد Dot بإيقاع مصطنع قليلًا؛ نفس الدفء العام لكن الإلقاء غير طبيعي. ليس تسجيل Dot الحقيقية. | Deliberately imperfect imitation of Dot; familiar warmth with an artificial cadence, never the genuine Dot take. |
| Pip / بيب | كائن غير ناطق: squeaks و clicks فقط، لا حوار مكتوب. تستخدم المؤثرات الحالية. | Nonverbal creature; squeaks and clicks only. No dialogue clip. |
| Creatures / الوحوش | Listener وRagpicker وKnuckler وLurker والـChoir: أصوات غير لغوية (whisper, groan, clicks, choir) وليست دبلجة. | Nonverbal creature cues; synthesized whisper, groan, clicks and choir layers, not voice acting. |

## الملفات الصوتية الموجودة حاليًا

هذه ليست دبلجة. الأسماء هي المفاتيح التي يحملها `Sfx.gd` فعليًا.

| المفتاح | الملف | النوع | الوصف |
|---|---|---|---|
| `step_tile` | `res://assets/audio/step_tile.ogg` | footsteps | خطوات على البلاط مع ثلاثة أخذات عشوائية. |
| `step_metal` | `res://assets/audio/step_metal.ogg` | footsteps | خطوات على المعدن مع رنين خفيف وثلاثة أخذات. |
| `step_water` | `res://assets/audio/step_water.ogg` | footsteps | خطوات في الماء مع رشّة وقطرات وثلاثة أخذات. |
| `bones` | `res://assets/audio/bones.ogg` | creature | رتيل العظام/الهيكل مع ثلاثة أخذات. |
| `clank` | `res://assets/audio/clank.ogg` | machinery | ارتطام معدن ثقيل. |
| `valve` | `res://assets/audio/valve.ogg` | machinery | دوران صمام وأنابيب. |
| `gate` | `res://assets/audio/gate.ogg` | machinery | فتح/إغلاق بوابة معدنية. |
| `steam` | `res://assets/audio/steam.ogg` | machinery | اندفاع بخار. |
| `spray` | `res://assets/audio/spray.ogg` | water | رشّة ماء/بخار قصيرة. |
| `pickup` | `res://assets/audio/pickup.ogg` | ui | لمعان/التقاط غرض. |
| `ui` | `res://assets/audio/ui.ogg` | ui | نقرة واجهة قصيرة. |
| `solve` | `res://assets/audio/solve.ogg` | ui | نغمة حل اللغز. |
| `wrong` | `res://assets/audio/wrong.ogg` | ui | إشارة خطأ مزدوجة. |
| `hit` | `res://assets/audio/hit.ogg` | combat | ضربة عنيفة. |
| `squeak` | `res://assets/audio/squeak.ogg` | creature | صرخة Pip/كائن صغير. |
| `clicks` | `res://assets/audio/clicks.ogg` | creature | نقرات كائن/آلية. |
| `drag` | `res://assets/audio/drag.ogg` | creature | سحب ثقيل وقطرات. |
| `phone` | `res://assets/audio/phone.ogg` | machinery | رنين هاتف قديم. |
| `whisper` | `res://assets/audio/whisper.ogg` | creature | همسات بلا كلمات؛ ليست دبلجة. |
| `surge` | `res://assets/audio/surge.ogg` | water | اندفاع ماء وهدير. |
| `radio` | `res://assets/audio/radio.ogg` | radio | تشويش راديو قصير. |
| `knock` | `res://assets/audio/knock.ogg` | machinery | طرقة معدنية. |
| `groan` | `res://assets/audio/groan.ogg` | creature | أنين منخفض غير لغوي. |
| `drip_0` | `res://assets/audio/drip_0.ogg` | water | قطرة ماء مختلفة الارتفاع. |
| `drip_1` | `res://assets/audio/drip_1.ogg` | water | قطرة ماء مختلفة الارتفاع. |
| `drip_2` | `res://assets/audio/drip_2.ogg` | water | قطرة ماء مختلفة الارتفاع. |
| `step_tile_1` | `res://assets/audio/step_tile_1.ogg` | footsteps | خطوات على البلاط مع ثلاثة أخذات عشوائية. |
| `step_tile_2` | `res://assets/audio/step_tile_2.ogg` | footsteps | خطوات على البلاط مع ثلاثة أخذات عشوائية. |
| `step_metal_1` | `res://assets/audio/step_metal_1.ogg` | footsteps | خطوات على المعدن مع رنين خفيف وثلاثة أخذات. |
| `step_metal_2` | `res://assets/audio/step_metal_2.ogg` | footsteps | خطوات على المعدن مع رنين خفيف وثلاثة أخذات. |
| `step_water_1` | `res://assets/audio/step_water_1.ogg` | footsteps | خطوات في الماء مع رشّة وقطرات وثلاثة أخذات. |
| `step_water_2` | `res://assets/audio/step_water_2.ogg` | footsteps | خطوات في الماء مع رشّة وقطرات وثلاثة أخذات. |
| `bones_1` | `res://assets/audio/bones_1.ogg` | creature | رتيل العظام/الهيكل مع ثلاثة أخذات. |
| `bones_2` | `res://assets/audio/bones_2.ogg` | creature | رتيل العظام/الهيكل مع ثلاثة أخذات. |
| `mood_threat` | `res://assets/audio/mood_threat.ogg` | mood | نبض توتر منخفض للمخاطر؛ loop. |
| `mood_safe` | `res://assets/audio/mood_safe.ogg` | mood | طبقة أمان خفيفة وإيقاعات بعيدة؛ loop. |
| `flood` | `res://assets/audio/flood.ogg` | water | ماء متدفق ودائر مع فقاعات؛ loop. |
| `splash` | `res://assets/audio/splash.ogg` | water | رشّة ماء. |
| `creak` | `res://assets/audio/creak.ogg` | machinery | صرير خشب/معدن. |
| `stamp` | `res://assets/audio/stamp.ogg` | machinery | طبع/ضربة ثقيلة. |
| `sluice` | `res://assets/audio/sluice.ogg` | water | فتح بوابة تصريف. |
| `bell` | `res://assets/audio/bell.ogg` | boss | رنين الجرس الكبير أو ارتطامه. |
| `whoosh` | `res://assets/audio/whoosh.ogg` | combat | حركة ذراع/مروحية هوائية. |
| `parry` | `res://assets/audio/parry.ogg` | combat | صدّ سلاح بمعدن رنّان. |
| `scuff` | `res://assets/audio/scuff.ogg` | combat | احتكاك حذاء. |
| `choir_inhale` | `res://assets/audio/choir_inhale.ogg` | boss | شهيق أو صرخة جوقة/أصوات الكائن؛ مؤثر غير لغوي. |
| `choir_shout` | `res://assets/audio/choir_shout.ogg` | boss | شهيق أو صرخة جوقة/أصوات الكائن؛ مؤثر غير لغوي. |
| `bell_slam` | `res://assets/audio/bell_slam.ogg` | boss | رنين الجرس الكبير أو ارتطامه. |
| `amb_prologue` | `res://assets/audio/amb_prologue.ogg` | ambience | طبقة أجواء مستمرة للمنطقة PROLOGUE؛ loop. |
| `amb_ch1` | `res://assets/audio/amb_ch1.ogg` | ambience | طبقة أجواء مستمرة للمنطقة CH1؛ loop. |
| `amb_ch2` | `res://assets/audio/amb_ch2.ogg` | ambience | طبقة أجواء مستمرة للمنطقة CH2؛ loop. |
| `amb_ch3` | `res://assets/audio/amb_ch3.ogg` | ambience | طبقة أجواء مستمرة للمنطقة CH3؛ loop. |
| `amb_ch4` | `res://assets/audio/amb_ch4.ogg` | ambience | طبقة أجواء مستمرة للمنطقة CH4؛ loop. |
| `amb_ch5` | `res://assets/audio/amb_ch5.ogg` | ambience | طبقة أجواء مستمرة للمنطقة CH5؛ loop. |
| `amb_ch6` | `res://assets/audio/amb_ch6.ogg` | ambience | طبقة أجواء مستمرة للمنطقة CH6؛ loop. |

## أصوات الشخصيات والوحوش غير اللغوية

| الشخص/الكائن | الملفات الحالية | ملاحظة |
|---|---|---|
| Pip | `res://assets/audio/squeak.ogg` | Nonverbal squeaks; no dialogue. |
| Ragpicker | `res://assets/audio/creak.ogg`<br>`res://assets/audio/scuff.ogg`<br>`res://assets/audio/drag.ogg`<br>`res://assets/audio/groan.ogg`<br>`res://assets/audio/bones.ogg`<br>`res://assets/audio/clank.ogg` | Coat creaks/scuffs, dragging, groans and combat impact cues. |
| Knuckler | `res://assets/audio/clicks.ogg`<br>`res://assets/audio/drag.ogg`<br>`res://assets/audio/groan.ogg`<br>`res://assets/audio/bones.ogg` | Clicking and nonverbal creature cues. |
| Listener | `res://assets/audio/whisper.ogg`<br>`res://assets/audio/drag.ogg`<br>`res://assets/audio/groan.ogg`<br>`res://assets/audio/bones.ogg` | Wordless whisper/drag/groan cues; not recorded speech. |
| Lurker | `res://assets/audio/drag.ogg`<br>`res://assets/audio/groan.ogg`<br>`res://assets/audio/bones.ogg` | Heap movement and nonverbal creature cues. |
| Choir / Undertone boss | `res://assets/audio/whisper.ogg`<br>`res://assets/audio/drag.ogg`<br>`res://assets/audio/groan.ogg`<br>`res://assets/audio/choir_inhale.ogg`<br>`res://assets/audio/choir_shout.ogg` | Boss/creature layers; dialogue labeled Undertone is separately listed in voice_clips. |

## مقاطع الحوار والرواية المطلوبة

النص المعروض هو النص المطلوب تسجيله. `source` يربط المقطع بسطر الكود.

### المقدمة: بداية الوردية (`prologue`) — 33 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `prologue_build_01` | Morrow | She votes for herself. I've seen the ballot. | `res://scripts/levels/Prologue.gd:55` |
| `prologue_build_02` | Morrow | New bulb. The depot may now be disappointed in itself with full visibility. | `res://scripts/levels/Prologue.gd:73` |
| `prologue_build_03` | Dot | That's you through. Pump 3, Lantern Junction, and report anything unusual. | `res://scripts/levels/Prologue.gd:91` |
| `prologue_build_04` | Morrow | The water is bright turquoise. | `res://scripts/levels/Prologue.gd:91` |
| `prologue_build_05` | Dot | ...Unusually? | `res://scripts/levels/Prologue.gd:91` |
| `prologue_build_06` | Morrow | 'Unusual' is doing a lot of work tonight. | `res://scripts/levels/Prologue.gd:91` |
| `prologue_build_07` | Morrow | Lamp works. It has found: a dark room. Outstanding. | `res://scripts/levels/Prologue.gd:98` |
| `prologue_conclusion_01` | Narrator | The depot remembers Morrow better than Morrow does. | `res://scripts/levels/Vignettes.gd:12` |
| `prologue_intro_01` | Narrator | Brindlewick Sanitation. Maintenance depot. 11:40 at night, on festival night. | `res://scripts/levels/Scenes.gd:83` |
| `prologue_intro_02` | Narrator | Morrow looks at his hand. One finger is missing. | `res://scripts/levels/Scenes.gd:85` |
| `prologue_intro_03` | Morrow | Right. There you are. In the lunchbox. Good start to the shift. | `res://scripts/levels/Scenes.gd:86` |
| `prologue_intro_04` | Dot | Night shift, this is dispatch. Morrow - are all your pieces present? | `res://scripts/levels/Scenes.gd:87` |
| `prologue_intro_05` | Morrow | Most of them. Define 'present'. | `res://scripts/levels/Scenes.gd:88` |
| `prologue_intro_06` | Dot | Hard hat, wrench, work order. And please try not to lose anything important. Again. | `res://scripts/levels/Scenes.gd:89` |
| `prologue_intro_07` | Narrator | Locker 7 first. | `res://scripts/levels/Scenes.gd:90` |
| `prologue_keepsake_01` | Narrator | A mint tin labelled 'SPARES - DO NOT EAT'. | `res://scripts/autoload/Game.gd:33` |
| `prologue_keepsake_02` | Narrator | Morrow, third one this month. Label them. - D. | `res://scripts/autoload/Game.gd:33` |
| `prologue_keepsake_03` | Narrator | A paper crown sealed in a jar. | `res://scripts/autoload/Game.gd:34` |
| `prologue_keepsake_04` | Unknown echo | King of the depot! All hail! ...Put me down, the pair of you. | `res://scripts/autoload/Game.gd:34` |
| `prologue_keepsake_05` | Narrator | A brass badge with the name scratched away. | `res://scripts/autoload/Game.gd:35` |
| `prologue_keepsake_06` | Narrator | ISSUED TO SENIOR STAFF. RETURN ON SEPARATION. | `res://scripts/autoload/Game.gd:35` |
| `prologue_portrait_01` | Radio | DOT WREN - DISPATCHER OF THE YEAR. | `res://scripts/levels/Prologue.gd:55` |
| `prologue_portrait_02` | Narrator | Eleven years running. | `res://scripts/levels/Prologue.gd:55` |
| `prologue_read_order_01` | Dot | Radio check. You've read it? Good. Test that lamp in the storage room before you go down. | `res://scripts/levels/Prologue.gd:115` |
| `prologue_read_order_02` | Morrow | You could say you were worried. | `res://scripts/levels/Prologue.gd:115` |
| `prologue_read_order_03` | Dot | I could requisition a new skeleton. That's paperwork. | `res://scripts/levels/Prologue.gd:115` |
| `prologue_take_gear_01` | Morrow | Hat on. Skull officially protected from the skull up. | `res://scripts/levels/Prologue.gd:106` |
| `prologue_vignette_01` | Narrator | A cot made up with a blanket folded the way nobody folds blankets. A card: 'M. - in case you can't find home again. D.' | `res://scripts/levels/Vignettes.gd:13` |
| `prologue_vignette_02` | Morrow | Again? | `res://scripts/levels/Vignettes.gd:13` |
| `prologue_vignette_03` | Narrator | Pencil marks on the bench leg, each dated. The oldest reads 'first day back' and records a skeleton's height. It has not changed since. | `res://scripts/levels/Vignettes.gd:14` |
| `prologue_vignette_04` | Morrow | Very thorough. Very pointless. | `res://scripts/levels/Vignettes.gd:14` |
| `prologue_vignette_05` | Narrator | A rota chalked on a bucket. Every name but one has been wiped and rewritten. Morrow's is scratched in with a nail. | `res://scripts/levels/Vignettes.gd:15` |
| `prologue_vignette_06` | Morrow | Somebody did not want me wiped off. | `res://scripts/levels/Vignettes.gd:15` |

### الفصل 1: انسداد روتيني (`ch1`) — 51 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch1_build_01` | Morrow | Latch pulled. Come on home. | `res://scripts/levels/Ch1.gd:98` |
| `ch1_build_02` | Morrow | Grate's up. Hello? Small squeaky colleague? | `res://scripts/levels/Ch1.gd:111` |
| `ch1_build_03` | Narrator | A rat made of plumbing fittings blinks one blue eye. | `res://scripts/levels/Ch1.gd:130` |
| `ch1_build_04` | Morrow | Pip. It says Pip on your... tail. | `res://scripts/levels/Ch1.gd:130` |
| `ch1_build_05` | Narrator | Pip squeaks near anything lost. Pip cannot fight, and never needs protecting. | `res://scripts/levels/Ch1.gd:130` |
| `ch1_build_06` | Dot | Lovely. Now go and check that pump. | `res://scripts/levels/Ch1.gd:130` |
| `ch1_build_07` | Morrow | Something is squeaking behind that grate. The switch must be down the duct. | `res://scripts/levels/Ch1.gd:143` |
| `ch1_conclusion_01` | Narrator | Lantern Junction was never just blocked. Things were being flushed down it on purpose. | `res://scripts/levels/Vignettes.gd:16` |
| `ch1_inspect_pump_01` | Morrow | Pump 3 is running backwards. Panel's locked. From the inside. | `res://scripts/levels/Ch1.gd:203` |
| `ch1_inspect_pump_02` | Dot | There's a narrow maintenance port in the south wall. You could... you know. Send a hand. | `res://scripts/levels/Ch1.gd:203` |
| `ch1_inspect_pump_03` | Morrow | You make it sound so normal. | `res://scripts/levels/Ch1.gd:203` |
| `ch1_inspect_pump_04` | Morrow | Still locked from inside. Port's in the south wall. | `res://scripts/levels/Ch1.gd:205` |
| `ch1_inspect_pump_05` | Narrator | A child's red shoe is lodged in the mechanism. Morrow eases it free. | `res://scripts/levels/Ch1.gd:213` |
| `ch1_inspect_pump_06` | Morrow | ...That wasn't the pipe. | `res://scripts/levels/Ch1.gd:213` |
| `ch1_inspect_pump_07` | Dot | Pipes carry sound. Bag it and clear Lantern Junction: three valves, painted markings. | `res://scripts/levels/Ch1.gd:213` |
| `ch1_intro_01` | Narrator | Lantern Junction. Every drain in the old quarter ends up here. | `res://scripts/levels/Scenes.gd:95` |
| `ch1_intro_02` | Dot | Service Tunnels. Pump 3 is past the junction, south-east. The station's by the ladder if you need it. | `res://scripts/levels/Scenes.gd:97` |
| `ch1_intro_03` | Morrow | Right. That pipe is screaming. I'll mark it urgent. | `res://scripts/levels/Scenes.gd:98` |
| `ch1_keepsake_01` | Narrator | A gold ring caught in a drain trap. | `res://scripts/autoload/Game.gd:36` |
| `ch1_keepsake_02` | Unknown echo | If I don't remember the wedding, I can't miss him. Can I? | `res://scripts/autoload/Game.gd:36` |
| `ch1_keepsake_03` | Narrator | A tiny rubber duck wearing a painted hard hat. | `res://scripts/autoload/Game.gd:37` |
| `ch1_keepsake_04` | Unknown echo | Squeak him when the pipe's clear. So I know you're all right. | `res://scripts/autoload/Game.gd:37` |
| `ch1_keepsake_05` | Narrator | One return to Lantern Street. Never used. | `res://scripts/autoload/Game.gd:38` |
| `ch1_keepsake_06` | Narrator | Meet me by the lamps. Seven. Don't forget. | `res://scripts/autoload/Game.gd:38` |
| `ch1_lights_out_01` | Narrator | One by one, the lights go out. | `res://scripts/levels/Ch1.gd:231` |
| `ch1_lights_out_02` | Undertone | You left me here. | `res://scripts/levels/Ch1.gd:231` |
| `ch1_lights_out_03` | Morrow | Dot. Who else is on shift? | `res://scripts/levels/Ch1.gd:231` |
| `ch1_lights_out_04` | Dot | Nobody. There is no one else underground. Restart the pump and get the lights back. | `res://scripts/levels/Ch1.gd:231` |
| `ch1_pump_restart_01` | Narrator | The pump roars, the right way round this time. | `res://scripts/levels/Scenes.gd:157` |
| `ch1_pump_restart_02` | Narrator | Something tall beneath the water folds up, and sinks. | `res://scripts/levels/Scenes.gd:159` |
| `ch1_pump_restart_03` | Narrator | A pressure surge bursts the Floodworks gate. | `res://scripts/levels/Scenes.gd:170` |
| `ch1_pump_restart_04` | Dot | That gauge just - Morrow, that's the flood gate. NEW PRIORITY: CONTAIN FLOODING. | `res://scripts/levels/Scenes.gd:172` |
| `ch1_pump_restart_05` | Morrow | A little leak becomes a big leak. A big leak becomes a meeting. | `res://scripts/levels/Scenes.gd:173` |
| `ch1_red_shoe_01` | Narrator | A child laughs. Someone calls: | `res://scripts/levels/Ch1.gd:213` |
| `ch1_red_shoe_02` | Unknown echo | Elly. | `res://scripts/levels/Ch1.gd:213` |
| `ch1_toggle_01` | Morrow | Clog's starved, spill's open, pump's fed. The pipe has stopped screaming. | `res://scripts/levels/Ch1.gd:186` |
| `ch1_toggle_02` | Narrator | Something squeaks from behind a grate in the pipe room, north of the junction. | `res://scripts/levels/Ch1.gd:186` |
| `ch1_vignette_01` | Narrator | Two tin cups on a bench. One has grown a skin of turquoise. The other is still warm. | `res://scripts/levels/Vignettes.gd:17` |
| `ch1_vignette_02` | Morrow | Who is keeping it warm? | `res://scripts/levels/Vignettes.gd:17` |
| `ch1_vignette_03` | Narrator | A crate stencilled NIGHT OF CLEAR WATERS - DOSING CONCENTRATE. Every bottle is empty. | `res://scripts/levels/Vignettes.gd:18` |
| `ch1_vignette_04` | Morrow | Leave yesterday behind. In bulk. | `res://scripts/levels/Vignettes.gd:18` |
| `ch1_vignette_05` | Narrator | A framed photograph hung low on the wall. Somebody has very carefully scraped out one of the faces. | `res://scripts/levels/Vignettes.gd:19` |
| `ch1_vignette_06` | Morrow | You can scrape the face. The frame still remembers the shape. | `res://scripts/levels/Vignettes.gd:19` |
| `ch1_vignette_07` | Narrator | A bed roll, a child's drawing of a tall man in an orange vest, and the words THE ONE WHO DID NOT LEAVE. | `res://scripts/levels/Vignettes.gd:20` |
| `ch1_vignette_08` | Morrow | That is a lot of vest. | `res://scripts/levels/Vignettes.gd:20` |
| `ch1_wing_done_01` | Morrow | Homes has water. The junction has a little, round the back way. | `res://scripts/levels/Wings.gd:37` |
| `ch1_wing_done_02` | Dot | The crossover. Nobody remembers it is there. | `res://scripts/levels/Wings.gd:37` |
| `ch1_wing_done_03` | Morrow | It remembers us. | `res://scripts/levels/Wings.gd:37` |
| `ch1_wing_radio_01` | Dot | That old manifold feeds Lantern Street. The floodgate interlock won't release until both mains read in band. | `res://scripts/levels/Wings.gd:35` |
| `ch1_wing_radio_02` | Morrow | And if I open everything? | `res://scripts/levels/Wings.gd:36` |
| `ch1_wing_radio_03` | Dot | Then it bursts, and you learn something. Read the diagram first. | `res://scripts/levels/Wings.gd:36` |

### الفصل 2: الماء له طريق (`ch2`) — 38 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch2_build_01` | Morrow | Turbine 1 is clear. Now it needs water: channel selector, control gallery. | `res://scripts/levels/Ch2.gd:97` |
| `ch2_build_02` | Morrow | Coupling's sheared. There'll be a spare in stores, north of the spillway. | `res://scripts/levels/Ch2.gd:111` |
| `ch2_build_03` | Dot | All three turbines. The lift has power. Get in before it changes its mind. | `res://scripts/levels/Ch2.gd:152` |
| `ch2_build_04` | Narrator | The lift rises through a shaft full of hanging pipes. | `res://scripts/levels/Ch2.gd:160` |
| `ch2_build_05` | Narrator | Faces surface in the water below, and sink, and surface. | `res://scripts/levels/Ch2.gd:161` |
| `ch2_build_06` | Undertone | Morrow. | `res://scripts/levels/Ch2.gd:162` |
| `ch2_build_07` | Narrator | A second set of pipes, labelled RECOLLECTION RETURN. The official sewer map does not show them. | `res://scripts/levels/Ch2.gd:170` |
| `ch2_build_08` | Morrow | Dot, what's a recollection return? | `res://scripts/levels/Ch2.gd:170` |
| `ch2_build_09` | Dot | ...An old name. Get that lift running. | `res://scripts/levels/Ch2.gd:170` |
| `ch2_conclusion_01` | Narrator | The turbines run on more than water. The city has been powered by what it threw away. | `res://scripts/levels/Vignettes.gd:21` |
| `ch2_intro_01` | Narrator | The Floodworks. Built to keep the city dry. Somewhere along the way it was taught to do something else. | `res://scripts/levels/Scenes.gd:102` |
| `ch2_intro_02` | Dot | You can see the lift from there. It stays dead until three turbines say otherwise. | `res://scripts/levels/Scenes.gd:104` |
| `ch2_intro_03` | Morrow | Three turbines, one channel. Classic. | `res://scripts/levels/Scenes.gd:105` |
| `ch2_keepsake_01` | Narrator | Half the ingredients have washed away. | `res://scripts/autoload/Game.gd:39` |
| `ch2_keepsake_02` | Narrator | Gran's plum ... two cups of ... bake until the house smells like Sunday. | `res://scripts/autoload/Game.gd:39` |
| `ch2_keepsake_03` | Narrator | A tin whistle with teeth marks. | `res://scripts/autoload/Game.gd:40` |
| `ch2_keepsake_04` | Unknown echo | Two blasts means run. One means lunch. Don't mix them up. | `res://scripts/autoload/Game.gd:40` |
| `ch2_keepsake_05` | Narrator | A heavy work glove, scorched at the palm. | `res://scripts/autoload/Game.gd:41` |
| `ch2_keepsake_06` | Unknown echo | The guard rail was off again. They said it never happened. | `res://scripts/autoload/Game.gd:41` |
| `ch2_rag_advice_01` | Morrow *(variant: story)* | One wrench hit staggers. A second disperses. Guard as it swings, or step clear. Or I could simply be elsewhere. | `res://scripts/levels/Ch2.gd:219` |
| `ch2_rag_advice_02` | Morrow *(variant: standard_night)* | Coats up, it swallows a blow. Coats down, it folds: before it knows me, or after it misses. Or I could simply be elsewhere. | `res://scripts/levels/Ch2.gd:219` |
| `ch2_turbine_count_01` | Morrow *(variant: 0)* | Primed turbines: 0 of 3. | `res://scripts/levels/Ch2.gd:154` |
| `ch2_turbine_count_02` | Morrow *(variant: 1)* | Primed turbines: 1 of 3. | `res://scripts/levels/Ch2.gd:154` |
| `ch2_turbine_count_03` | Morrow *(variant: 2)* | Primed turbines: 2 of 3. | `res://scripts/levels/Ch2.gd:154` |
| `ch2_vignette_01` | Narrator | Output up eleven percent after festival night. Every year. Do not ask why. - Supervisor. | `res://scripts/levels/Vignettes.gd:22` |
| `ch2_vignette_02` | Morrow | Asking why is in the handbook. Page two. | `res://scripts/levels/Vignettes.gd:22` |
| `ch2_vignette_03` | Narrator | Buttons, spectacles, one wedding shoe, each labelled with a street name instead of an owner. | `res://scripts/levels/Vignettes.gd:23` |
| `ch2_vignette_04` | Morrow | It is not stealing. It is filing. | `res://scripts/levels/Vignettes.gd:23` |
| `ch2_vignette_05` | Narrator | A sealed jar of turquoise water. Held to the ear, someone inside is counting stairs. | `res://scripts/levels/Vignettes.gd:24` |
| `ch2_vignette_06` | Morrow | Seventy-one. That is Dot's service stair. | `res://scripts/levels/Vignettes.gd:24` |
| `ch2_vignette_07` | Narrator | Scorched bandages soaking in a bucket, and an accident form that was never filed. | `res://scripts/levels/Vignettes.gd:25` |
| `ch2_vignette_08` | Morrow | If it is not on paper, the city thinks it did not happen. | `res://scripts/levels/Vignettes.gd:25` |
| `ch2_wake_ragpicker_01` | Narrator | Through the observation window, a heap of workers' coats stands up. | `res://scripts/levels/Ch2.gd:219` |
| `ch2_wake_ragpicker_02` | Dot | I have a note here: 'Ragpickers. They see light and hear noise. Watch the head.' | `res://scripts/levels/Ch2.gd:219` |
| `ch2_wake_ragpicker_03` | Dot | There's a locker back there, and a purge lever on the steam main. Creatures come to noise. Steam doesn't care what they're made of. | `res://scripts/levels/Ch2.gd:219` |
| `ch2_wing_intro_01` | Dot | The lift interlock runs through the old Float Works. Two channels, both running hard. | `res://scripts/levels/Wings.gd:48` |
| `ch2_wing_intro_02` | Morrow | And the walkway? | `res://scripts/levels/Wings.gd:49` |
| `ch2_wing_intro_03` | Dot | Was crates. It can be crates again. Shove them; the water does the carrying. | `res://scripts/levels/Wings.gd:49` |

### الفصل 2 — جناح Float Works (`ch2_wing`) — 6 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch2_wing_radio_hint_01` | Dot | Ballast crates float, and whatever floats goes where the water goes. It only stops when something stops it. | `res://scripts/levels/annex/FloatWorks.gd:67` |
| `ch2_wing_radio_hint_02` | Dot | Your only door through that wall is level with one bar. The bar stops a crate. Further on there's no bar there, so what else can stop a crate? | `res://scripts/levels/annex/FloatWorks.gd:68` |
| `ch2_wing_radio_hint_03` | Dot | Bar A up first, then shove the west crate into the near channel. On the far channel, the first crate you send becomes the stopper for the second. | `res://scripts/levels/annex/FloatWorks.gd:69` |
| `ch2_wing_secret_01` | Morrow | My handwriting. I don't remember writing it. | `res://scripts/levels/annex/FloatWorks.gd:74` |
| `ch2_wing_wing_finish_01` | Morrow | Built a bridge out of rubbish and bad current. That's the job, really. | `res://scripts/levels/annex/FloatWorks.gd:71` |
| `ch2_wing_wing_finish_02` | Dot | Lift interlock just cleared. Water has a way. Today it was yours. | `res://scripts/levels/annex/FloatWorks.gd:72` |

### الفصل 3: المدينة المنسية (`ch3`) — 38 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch3_build_01` | Municipal recording | Echoes interfere with radio signals. A true municipal transmitter reads low steady, middle pulsing, high silent. Trust the pattern, not the voice. | `res://scripts/levels/Ch3.gd:84` |
| `ch3_build_02` | Morrow | Three Dots. I want a second opinion. The inspection office had equipment. | `res://scripts/levels/Ch3.gd:108` |
| `ch3_build_03` | Dot | That's the one. The others weren't me. Sorry. It's learned how I say 'love'. | `res://scripts/levels/Ch3.gd:112` |
| `ch3_build_04` | Morrow | That wasn't Dot. Dot has never told me to hurry without adding a complaint. | `res://scripts/levels/Ch3.gd:114` |
| `ch3_conclusion_01` | Narrator | The old city was not abandoned. Its people forgot it was theirs. | `res://scripts/levels/Vignettes.gd:26` |
| `ch3_demo_01` | Narrator | Beyond the glass, a telephone rings. | `res://scripts/levels/Ch3.gd:179` |
| `ch3_demo_02` | Dot | Don't move. Watch. It's blind. It goes where the noise is. | `res://scripts/levels/Ch3.gd:179` |
| `ch3_false_dot_01` | False Dot (imitation) | Morrow, love, it's Dot. Door A. Quickly now. | `res://scripts/levels/Ch3.gd:88` |
| `ch3_false_dot_02` | False Dot (imitation) | It's Dot. Door B. And take your time, the floor's slick. | `res://scripts/levels/Ch3.gd:89` |
| `ch3_false_dot_03` | False Dot (imitation) | This is Dot. This is Dot. Door C. This is Dot. | `res://scripts/levels/Ch3.gd:90` |
| `ch3_intro_01` | Narrator | Streets under the streets. Shop signs still behind their glass. Nobody upstairs remembers the address. | `res://scripts/levels/Scenes.gd:109` |
| `ch3_intro_02` | Dot | Old City Drains. There's a tram tunnel to the Quiet Plant, past the signal box. | `res://scripts/levels/Scenes.gd:110` |
| `ch3_intro_03` | Morrow | Somebody bricked up a whole high street and didn't mention it. | `res://scripts/levels/Scenes.gd:111` |
| `ch3_intro_04` | Dot | ...Somebody might not have been able to. | `res://scripts/levels/Scenes.gd:112` |
| `ch3_keepsake_01` | Narrator | The bell from a flooded shop door. | `res://scripts/autoload/Game.gd:42` |
| `ch3_keepsake_02` | Unknown echo | Good morning! We're always open. We've always been open. | `res://scripts/autoload/Game.gd:42` |
| `ch3_keepsake_03` | Narrator | Both picture frames are blank. | `res://scripts/autoload/Game.gd:43` |
| `ch3_keepsake_04` | Unknown echo | I kept the locket. Why did I keep the locket? | `res://scripts/autoload/Game.gd:43` |
| `ch3_keepsake_05` | Narrator | A child's skate, one wheel missing. | `res://scripts/autoload/Game.gd:44` |
| `ch3_keepsake_06` | Unknown echo | Elly, not so fast! Elly! | `res://scripts/autoload/Game.gd:44` |
| `ch3_physics_process_01` | Dot | Walking is safe unless you brush past it. Running isn't. There's a fan on the west wall, and cans carry nicely. Door's open. | `res://scripts/levels/Ch3.gd:215` |
| `ch3_read_photo_01` | Narrator | MORROW BELL - SENIOR MAINTENANCE ENGINEER. | `res://scripts/levels/Ch3.gd:183`<br>`res://scripts/levels/Ch3.gd:187` |
| `ch3_read_photo_02` | Narrator | A man and a woman outside the Quiet Plant. He has a chipped front tooth. | `res://scripts/levels/Ch3.gd:187` |
| `ch3_read_photo_04` | Morrow | ...Dot. That's my tooth. | `res://scripts/levels/Ch3.gd:187` |
| `ch3_read_photo_05` | Narrator | The radio hisses for a long time. | `res://scripts/levels/Ch3.gd:187` |
| `ch3_read_photo_06` | Dot | I knew you. Before you died. Come to the Plant and I'll... I'll try to say it properly. | `res://scripts/levels/Ch3.gd:187` |
| `ch3_vignette_01` | Narrator | 'Proprietor since always.' The varnish has been wiped where a hand touches it every morning. | `res://scripts/levels/Vignettes.gd:27` |
| `ch3_vignette_02` | Morrow | Someone still comes to say good morning. | `res://scripts/levels/Vignettes.gd:27` |
| `ch3_vignette_03` | Narrator | A small bed with one roller skate under it. The other one is elsewhere. | `res://scripts/levels/Vignettes.gd:28` |
| `ch3_vignette_04` | Morrow | Elly, not so fast. | `res://scripts/levels/Vignettes.gd:28` |
| `ch3_vignette_05` | Narrator | A stack of letters marked RETURN - ADDRESSEE DOES NOT RECALL. | `res://scripts/levels/Vignettes.gd:29` |
| `ch3_vignette_06` | Morrow | Return to what? | `res://scripts/levels/Vignettes.gd:29` |
| `ch3_vignette_07` | Narrator | A crate of printed notices: YOUR STREET HAS BEEN SIMPLIFIED FOR YOUR COMFORT. | `res://scripts/levels/Vignettes.gd:30` |
| `ch3_vignette_08` | Morrow | I liked it complicated. | `res://scripts/levels/Vignettes.gd:30` |
| `ch3_wing_done_01` | Morrow | Signal cells seated. The tunnel lamps are waking up. | `res://scripts/levels/Wings.gd:43` |
| `ch3_wing_radio_01` | Dot | The tram depot's relay store. Three signal cells in there, and you need all of them for the tunnel. | `res://scripts/levels/Wings.gd:41` |
| `ch3_wing_radio_02` | Morrow | Something is already in there. | `res://scripts/levels/Wings.gd:42` |
| `ch3_wing_radio_03` | Dot | Then don't run. Stay low, keep out of its eyes, and use the lockers. | `res://scripts/levels/Wings.gd:42` |

### الفصل 4: مصنع الهدوء (`ch4`) — 47 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch4_build_01` | Morrow | Locked. The key tag says it lives in the cabinet duct, west along the north wall. | `res://scripts/levels/Ch4.gd:101` |
| `ch4_build_02` | Morrow | Interlock. All three pipes need to be safe first. | `res://scripts/levels/Ch4.gd:155` |
| `ch4_build_03` | Morrow | Purge sequence. Timed to the fireworks. Locked with a superintendent's key. | `res://scripts/levels/Ch4.gd:168` |
| `ch4_build_04` | Morrow | I'm asking. Give me the night. | `res://scripts/levels/Ch4.gd:179` |
| `ch4_build_05` | Dot | It's on the plant floor with you. Walk. If it crowds you, find the water channel by the west wall. | `res://scripts/levels/Ch4.gd:188` |
| `ch4_conclusion_01` | Narrator | Vale did not invent the forgetting. He industrialised it, and told himself it was kindness. | `res://scripts/levels/Vignettes.gd:31` |
| `ch4_intercom_01` | Narrator | The intercom clicks. A small voice: | `res://scripts/levels/Ch4.gd:179` |
| `ch4_intercom_02` | Unknown echo | ...did anyone ask us? | `res://scripts/levels/Ch4.gd:179` |
| `ch4_intro_01` | Narrator | White tile. Glass tanks. Turquoise liquid moving through clear tubes, very quietly. | `res://scripts/levels/Scenes.gd:116` |
| `ch4_intro_02` | Dot | The Quiet Plant. There's an orientation terminal in the next room. You should hear it from them before you hear it from me. | `res://scripts/levels/Scenes.gd:117` |
| `ch4_intro_03` | Morrow | 'From me'? Dot. What did you do here? | `res://scripts/levels/Scenes.gd:118` |
| `ch4_intro_04` | Dot | Night crew. A long time ago. Read the terminal, Morrow. | `res://scripts/levels/Scenes.gd:119` |
| `ch4_keepsake_01` | Narrator | The signature line has been filled in by a machine. | `res://scripts/autoload/Game.gd:45` |
| `ch4_keepsake_02` | Narrator | CONSENT ASSUMED UNDER MUNICIPAL ORDER 14. - Office of Public Calm | `res://scripts/autoload/Game.gd:45` |
| `ch4_keepsake_03` | Narrator | The Quiet Plant night crew. One face is tall and bony-looking. | `res://scripts/autoload/Game.gd:46` |
| `ch4_keepsake_04` | Narrator | Back row: D. Wren, M. Bell, A. Vale. Friday. | `res://scripts/autoload/Game.gd:46` |
| `ch4_keepsake_05` | Narrator | 'WORLD'S OKAYEST ENGINEER'. | `res://scripts/autoload/Game.gd:47` |
| `ch4_keepsake_06` | Unknown echo | Morrow, you chipped your tooth on the mug, not the mug on your tooth. | `res://scripts/autoload/Game.gd:47` |
| `ch4_meet_vale_01` | Narrator | The Undertone bursts through the glass piping. Vale runs for the reservoir. | `res://scripts/levels/Ch4.gd:235` |
| `ch4_meet_vale_02` | Dot | Morrow? Morr— the signal's— ...take the ladder— | `res://scripts/levels/Ch4.gd:235` |
| `ch4_orientation_01` | Radio | Welcome to the Quiet Plant. Nothing troubles you for long. | `res://scripts/levels/Ch4.gd:210` |
| `ch4_orientation_02` | Municipal recording | Citizens once volunteered to have painful memories removed. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_03` | Municipal recording | Under Order 14, the programme now serves everyone. Consent is assumed. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_04` | Dot | Years ago the Separator overloaded. You were alive. You went in. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_05` | Dot | You stopped it reaching the city. You didn't come out. The Undertone brought you back, with scraps. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_06` | Dot | I helped hide it. I was afraid they'd take you apart as evidence. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_07` | Morrow | You should have told me. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_08` | Dot | I know. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_09` | Morrow | You can start now. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_orientation_10` | Dot | ...Breach kit's on the plant floor, east end. Three pipes feed an unstable chamber below. | `res://scripts/levels/Ch4.gd:214` |
| `ch4_vale_01` | Vale | Mr. Bell. You look well, considering. | `res://scripts/levels/Scenes.gd:192` |
| `ch4_vale_02` | Morrow | You know my name. That makes one of us who's sure of it. | `res://scripts/levels/Scenes.gd:193` |
| `ch4_vale_03` | Vale | At midnight the fireworks go up. Nobody will hear the Separator being destroyed. | `res://scripts/levels/Scenes.gd:194` |
| `ch4_vale_04` | Vale | A city cannot live inside its worst day forever. | `res://scripts/levels/Scenes.gd:195` |
| `ch4_vale_05` | Morrow | Maybe not. But someone ought to get a say. | `res://scripts/levels/Scenes.gd:196` |
| `ch4_vale_06` | Narrator | Behind the glass, Vale turns a key. The control room locks him out of reach, and the purge begins. | `res://scripts/levels/Scenes.gd:197` |
| `ch4_vignette_01` | Narrator | A procedures manual. Beside 'consent is assumed', in small neat writing: 'is it?' It has been crossed out twice. | `res://scripts/levels/Vignettes.gd:32` |
| `ch4_vignette_02` | Morrow | He asked. Then he stopped. | `res://scripts/levels/Vignettes.gd:32` |
| `ch4_vignette_03` | Narrator | Restraint buckles, a glass of water, and a tally of days scratched by someone who kept losing count. | `res://scripts/levels/Vignettes.gd:33` |
| `ch4_vignette_04` | Morrow | Ask first. It is not a difficult rule. | `res://scripts/levels/Vignettes.gd:33` |
| `ch4_vignette_05` | Narrator | A hand of cards left mid-game. Four seats. The score pad lists D. Wren, M. Bell, A. Vale and 'the new lad'. | `res://scripts/levels/Vignettes.gd:34` |
| `ch4_vignette_06` | Morrow | M. Bell. I was winning. | `res://scripts/levels/Vignettes.gd:34` |
| `ch4_vignette_07` | Narrator | A jar set apart from the others. The label gives a date eight minutes to midnight. | `res://scripts/levels/Vignettes.gd:35` |
| `ch4_vignette_08` | Morrow | Somebody wanted to keep those eight minutes from me. | `res://scripts/levels/Vignettes.gd:35` |
| `ch4_wing_intro_01` | Vale | The lamp ward. Three light-eyes hold the interlock. Keep yourself in the light. | `res://scripts/levels/Wings.gd:50` |
| `ch4_wing_intro_02` | Morrow | Why? What's in the dark? | `res://scripts/levels/Wings.gd:51` |
| `ch4_wing_intro_03` | Vale | The part of the night shift we could not wake. | `res://scripts/levels/Wings.gd:51` |

### الفصل 4 — جناح Lamp Ward (`ch4_wing`) — 7 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch4_wing_radio_hint_01` | Dot | Those clickers will not set foot in a floodlight. Stand in a beam and they can look all they like. | `res://scripts/levels/annex/LampWard.gd:65` |
| `ch4_wing_radio_hint_02` | Dot | Three light-eyes, two lamps. One beam has to pass through two eyes. Which two sit side by side in a straight line? | `res://scripts/levels/annex/LampWard.gd:66` |
| `ch4_wing_radio_hint_03` | Dot | Feed the middle pair from the lamp beside them by way of the two mirrors on the east wall. The third eye belongs to the far west lamp. | `res://scripts/levels/annex/LampWard.gd:67` |
| `ch4_wing_secret_01` | Morrow | Waiting for what? | `res://scripts/levels/annex/LampWard.gd:72` |
| `ch4_wing_wing_finish_01` | Morrow | All three looking at the light. Everything else looking at the floor. | `res://scripts/levels/annex/LampWard.gd:132` |
| `ch4_wing_wing_finish_02` | Vale | We built the ward so the memories would never be left in the dark. | `res://scripts/levels/annex/LampWard.gd:133` |
| `ch4_wing_wing_finish_03` | Morrow | Somebody turned the lamps away. | `res://scripts/levels/annex/LampWard.gd:134` |

### الفصل 5: الشيء تحت المدينة (`ch5`) — 41 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch5_conclusion_01` | Narrator | The Undertone is not an enemy that wants to drown the city. It wants not to be thrown away twice. | `res://scripts/levels/Vignettes.gd:36` |
| `ch5_final_day_chamber_alarm_01` | Narrator *(variant: 1)* | Red lamps. A tall living man shouting down a corridor: | `res://scripts/levels/Ch5.gd:5` |
| `ch5_final_day_chamber_alarm_02` | Morrow *(variant: 2)* | Everyone out. Leave the coats. Out. | `res://scripts/levels/Ch5.gd:5` |
| `ch5_final_day_chamber_choice_01` | Narrator *(variant: 1)* | Vale, younger, pale: | `res://scripts/levels/Ch5.gd:6` |
| `ch5_final_day_chamber_choice_02` | Vale *(variant: 2)* | If it stops now, everything comes back at once. Keep it running, Bell. Please. | `res://scripts/levels/Ch5.gd:6` |
| `ch5_final_day_chamber_truth_01` | Narrator *(variant: 1)* | A hand on the great lever. | `res://scripts/levels/Ch5.gd:7` |
| `ch5_final_day_chamber_truth_02` | Morrow *(variant: 2)* | Then I stop it from inside. | `res://scripts/levels/Ch5.gd:7` |
| `ch5_final_day_chamber_truth_03` | Narrator *(variant: 3)* | The door seals behind him. The city sleeps through it. | `res://scripts/levels/Ch5.gd:7` |
| `ch5_intro_01` | Narrator | Checkerboard walkways over black water. Doors standing alone in the air. | `res://scripts/levels/Scenes.gd:123` |
| `ch5_intro_02` | Narrator | Something tall paces the hub ahead. | `res://scripts/levels/Scenes.gd:124` |
| `ch5_intro_03` | Morrow | Dot? ...No signal. All right. Visible walkway, readable map, one job at a time. | `res://scripts/levels/Scenes.gd:125` |
| `ch5_keepsake_01` | Narrator | A toy horse, worn smooth by small hands. | `res://scripts/autoload/Game.gd:48` |
| `ch5_keepsake_02` | Unknown echo | He went to live on a farm. He went to live on a farm. | `res://scripts/autoload/Game.gd:48` |
| `ch5_keepsake_03` | Narrator | Stopped at eleven fifty-two. | `res://scripts/autoload/Game.gd:49` |
| `ch5_keepsake_04` | Unknown echo | Eight minutes. Get them out. I can give you eight minutes. | `res://scripts/autoload/Game.gd:49` |
| `ch5_keepsake_05` | Narrator | The ink has run into a turquoise bloom. | `res://scripts/autoload/Game.gd:50` |
| `ch5_keepsake_06` | Narrator | Dot - if the plant goes, don't let them tidy me away. | `res://scripts/autoload/Game.gd:50` |
| `ch5_pool_01` | Undertone | They threw us away. | `res://scripts/levels/Ch5.gd:193` |
| `ch5_pool_02` | Morrow | Some of them were trying to survive. | `res://scripts/levels/Ch5.gd:193` |
| `ch5_pool_03` | Undertone | So am I. | `res://scripts/levels/Ch5.gd:193` |
| `ch5_quiet_pool_01` | Narrator | She asks to forget his face, because seeing it in every crowd is killing her. Afterwards she passes his photograph and asks who it is. | `res://scripts/levels/Ch5.gd:187` |
| `ch5_quiet_pool_02` | Narrator | He forgets the injury. The guard rail is never fixed, because nobody remembers it was off. | `res://scripts/levels/Ch5.gd:188` |
| `ch5_quiet_pool_03` | Narrator | She forgets that he died. She still puts the bowl down every morning, and does not know why she cries. | `res://scripts/levels/Ch5.gd:189` |
| `ch5_tag_count_01` | Morrow *(variant: 0)* | Three slots. I've got 0 of the tags. | `res://scripts/levels/Ch5.gd:95` |
| `ch5_tag_count_02` | Morrow *(variant: 1)* | Three slots. I've got 1 of the tags. | `res://scripts/levels/Ch5.gd:95` |
| `ch5_tag_count_03` | Morrow *(variant: 2)* | Three slots. I've got 2 of the tags. | `res://scripts/levels/Ch5.gd:95` |
| `ch5_timeline_done_01` | Morrow | Alarm. Choice. Truth. I got them out, then I stayed. | `res://scripts/levels/Ch5.gd:176` |
| `ch5_timeline_done_02` | Vale | You stayed. I have had to live with asking you not to. | `res://scripts/levels/Ch5.gd:176` |
| `ch5_timeline_done_03` | Narrator | Vale starts the purge from the reservoir platform. The Undertone rises to its full height. | `res://scripts/levels/Ch5.gd:176` |
| `ch5_timeline_done_04` | Morrow | Three jobs: lower the walkway, free the ladder, seal the rupture. One at a time. | `res://scripts/levels/Ch5.gd:176` |
| `ch5_vignette_01` | Narrator | A portrait hangs in mid-air above the walkway. It has Dot's glasses and somebody else's smile. | `res://scripts/levels/Vignettes.gd:37` |
| `ch5_vignette_02` | Morrow | It is putting people together from what it has. | `res://scripts/levels/Vignettes.gd:37` |
| `ch5_vignette_03` | Narrator | A bench facing the black water, worn pale in one spot by years of sitting. | `res://scripts/levels/Vignettes.gd:38` |
| `ch5_vignette_04` | Morrow | It has been waiting to be asked. | `res://scripts/levels/Vignettes.gd:38` |
| `ch5_vignette_05` | Narrator | A crate of hard hats from the overload. One has a crown of dents and the initials M.B. | `res://scripts/levels/Vignettes.gd:39` |
| `ch5_vignette_06` | Morrow | That one saved somebody. | `res://scripts/levels/Vignettes.gd:39` |
| `ch5_vignette_07` | Narrator | No voices at all, only a child breathing slowly, asleep. | `res://scripts/levels/Vignettes.gd:40` |
| `ch5_vignette_08` | Morrow | Some things were given up to keep them safe. | `res://scripts/levels/Vignettes.gd:40` |
| `ch5_wing_intro_01` | Dot | The drowned archive. Its recorders still run. They'll keep anything you do. | `res://scripts/levels/Wings.gd:52` |
| `ch5_wing_intro_02` | Morrow | Keep it how? | `res://scripts/levels/Wings.gd:53` |
| `ch5_wing_intro_03` | Dot | Play it back. Exactly. So be someone worth repeating. | `res://scripts/levels/Wings.gd:53` |

### الفصل 5 — جناح Echo Archive (`ch5_wing`) — 9 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch5_wing_radio_hint_01` | Dot | That door wants weight on the yellow plate, and you can't be in two places. The recorder thinks otherwise. | `res://scripts/levels/annex/EchoArchive.gd:102` |
| `ch5_wing_radio_hint_02` | Dot | An echo repeats your timing exactly. In the second hall it must stand on orange long enough for you to get through, then walk to green by itself. | `res://scripts/levels/annex/EchoArchive.gd:103` |
| `ch5_wing_radio_hint_03` | Dot | Twin recorder: first echo goes to violet and stays. While it replays, violet holds the small gate, so record a second walk in to blue. | `res://scripts/levels/annex/EchoArchive.gd:104` |
| `ch5_wing_radio_hint_04` | Dot | Last hall: the doors are jammed open now, so your echoes are free for other work. Leave one on the white plate and the lamp will keep the clickers off the winch. | `res://scripts/levels/annex/EchoArchive.gd:105` |
| `ch5_wing_secret_01` | Elly | You stand there, and I'll be you, and you can go. | `res://scripts/levels/annex/EchoArchive.gd:121` |
| `ch5_wing_secret_02` | Morrow | ...She was teaching me this. | `res://scripts/levels/annex/EchoArchive.gd:122` |
| `ch5_wing_wing_finish_01` | Morrow | Three of me down here, and I was the slow one. | `res://scripts/levels/annex/EchoArchive.gd:118` |
| `ch5_wing_wing_finish_02` | Undertone | You always came back for yourself. Never for us. | `res://scripts/levels/annex/EchoArchive.gd:119` |
| `ch5_wing_wing_finish_03` | Dot | Console's listening, Morrow. Come on up. | `res://scripts/levels/annex/EchoArchive.gd:120` |

### الفصل 6: ما نحتفظ به (`ch6`) — 25 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch6_build_01` | Dot | I came down the service stairs. Seventy-one of them. You owe me a knee. | `res://scripts/levels/Ch6.gd:65` |
| `ch6_build_02` | Morrow | I have spares. | `res://scripts/levels/Ch6.gd:65` |
| `ch6_build_03` | Dot | Whatever you choose up there, it's yours. I've made enough choices for you. | `res://scripts/levels/Ch6.gd:65` |
| `ch6_build_04` | Vale | Why? I'd have erased it. I'd have erased you. | `res://scripts/levels/Ch6.gd:84` |
| `ch6_build_05` | Morrow | I don't leave people under beams. It's in the handbook. Page one. | `res://scripts/levels/Ch6.gd:84` |
| `ch6_build_06` | Vale | ...The pressure release, the signal relay, the dry barrier. It will sweep the platform. Watch for the light. | `res://scripts/levels/Ch6.gd:84` |
| `ch6_conclusion_01` | Narrator | Whatever Morrow chooses, somebody has to be asked. That is the whole job. | `res://scripts/levels/Vignettes.gd:41` |
| `ch6_final_talk_01` | Undertone | We kept what they threw away. Their weddings. Their children. Their worst day. | `res://scripts/levels/Scenes.gd:208` |
| `ch6_final_talk_02` | Vale | I gave them quiet. I would have told you I'd do it again. I find I can't quite finish the sentence. | `res://scripts/levels/Scenes.gd:210` |
| `ch6_final_talk_03` | Dot | Whatever you choose, Morrow, I'll sign the form. This time I'll read it first. | `res://scripts/levels/Scenes.gd:212` |
| `ch6_final_talk_04` | Morrow | Then let's decide what we keep. | `res://scripts/levels/Scenes.gd:213` |
| `ch6_intro_01` | Narrator | The reservoir. The Undertone stands round the control platform, made of everything the city would not keep. | `res://scripts/levels/Scenes.gd:131` |
| `ch6_intro_02` | Vale | Don't. Leave me under it. I've given it reasons enough. | `res://scripts/levels/Scenes.gd:133` |
| `ch6_intro_03` | Undertone | He would end us. | `res://scripts/levels/Scenes.gd:135` |
| `ch6_intro_04` | Morrow | He's also under a beam. First things first. | `res://scripts/levels/Scenes.gd:136` |
| `ch6_intro_05` | Dot | I came down seventy-one stairs. Tell me there's a plan. | `res://scripts/levels/Scenes.gd:139` |
| `ch6_intro_06` | Morrow | There's a wrench. | `res://scripts/levels/Scenes.gd:141` |
| `ch6_relay_done_01` | Narrator | The carrier catches. Under the hiss, very far off, thousands of people are humming the same song - in tune. | `res://scripts/levels/Ch6.gd:133` |
| `ch6_relay_done_02` | Dot | That is the municipal signal. That is us. | `res://scripts/levels/Ch6.gd:133` |
| `ch6_vignette_01` | Narrator | 'Step 9: notify those affected.' Step 9 has been removed with a razor. | `res://scripts/levels/Vignettes.gd:42` |
| `ch6_vignette_02` | Morrow | Page torn. Rule stands. | `res://scripts/levels/Vignettes.gd:42` |
| `ch6_vignette_03` | Narrator | The handset hisses. Very far off, thousands of people are trying to remember the same song. | `res://scripts/levels/Vignettes.gd:43` |
| `ch6_vignette_04` | Morrow | Hold the line. | `res://scripts/levels/Vignettes.gd:43` |
| `ch6_vignette_05` | Narrator | A thermos and a knee brace, left at the foot of the service stairs. | `res://scripts/levels/Vignettes.gd:44` |
| `ch6_vignette_06` | Morrow | She did owe the climb. | `res://scripts/levels/Vignettes.gd:44` |

### الفاصل 1: الفيضان (`interlude_1`) — 8 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `interlude_1_arrive_01` | Dot | I can hear it on the line. Bleed valves on the landings - they'll buy you seconds, if you can spare them. | `res://scripts/levels/Overflow.gd:172` |
| `interlude_1_arrive_02` | Morrow | Something grabbed this grating from the other side. It's bent downward. | `res://scripts/levels/Overflow.gd:174` |
| `interlude_1_arrive_03` | Undertone | Stay. It is quiet under the water. | `res://scripts/levels/Overflow.gd:176` |
| `interlude_1_arrive_04` | Morrow | Tempting. No. | `res://scripts/levels/Overflow.gd:176` |
| `interlude_1_build_01` | Morrow | Door. Shut. Stay shut. Thank you. | `res://scripts/levels/Overflow.gd:129` |
| `interlude_1_opening_01` | Narrator | The burst main has found the old surge shaft. Morrow is standing at the bottom of it. | `res://scripts/levels/Overflow.gd:193` |
| `interlude_1_opening_02` | Narrator | Every spillway in the district is emptying into it at once. | `res://scripts/levels/Overflow.gd:195` |
| `interlude_1_opening_03` | Dot | Up! Service door at the top. Don't argue with the water, Morrow - just go up! | `res://scripts/levels/Overflow.gd:200` |

### الفاصل 2: الخزان العظيم (`interlude_2`) — 10 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `interlude_2_build_01` | Morrow | Somebody built a cathedral and then filled it with runoff. | `res://scripts/levels/Cistern.gd:96` |
| `interlude_2_build_02` | Dot | The causeway to the west island is under there somewhere. Water doesn't have to be where you left it. | `res://scripts/levels/Cistern.gd:96` |
| `interlude_2_memorial_01` | Narrator | Seven names. The fourth is M. BELL. Beneath it, scratched in later: 'He went back.' | `res://scripts/levels/Cistern.gd:157` |
| `interlude_2_memorial_02` | Morrow | Dot. There's a wall down here with my name on it. | `res://scripts/levels/Cistern.gd:159` |
| `interlude_2_memorial_03` | Dot | ...You weren't supposed to have to read that on your own. Come up when you're ready. I'll be on the line. | `res://scripts/levels/Cistern.gd:160` |
| `interlude_2_opening_01` | Narrator | The Great Cistern. It held a week of the city's water, once. It holds rather more than that now. | `res://scripts/levels/Cistern.gd:196` |
| `interlude_2_opening_02` | Narrator | The pontoons ride whatever height the water is given. | `res://scripts/levels/Cistern.gd:198` |
| `interlude_2_opening_03` | Dot | Sluice wheels set the level. Fill it to float a bridge. Drain it to find what it's sitting on. | `res://scripts/levels/Cistern.gd:200` |
| `interlude_2_opening_04` | Morrow | And if I drain all of it? | `res://scripts/levels/Cistern.gd:201` |
| `interlude_2_opening_05` | Dot | Then you'll see the bottom. Some people would rather you didn't. | `res://scripts/levels/Cistern.gd:202` |

### الفاصل 3: خط الضغط (`interlude_3`) — 5 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `interlude_3_build_01` | Morrow | Half of these plates are more rust than plate. | `res://scripts/levels/PressLine.gd:115` |
| `interlude_3_build_02` | Dot | Maintenance rule: bright rivets were replaced this decade. The rest were not. | `res://scripts/levels/PressLine.gd:115` |
| `interlude_3_opening_01` | Narrator | Vale's purge has woken the whole plant. The service line between the two of them is running flat out. | `res://scripts/levels/PressLine.gd:212` |
| `interlude_3_opening_02` | Narrator | Red lamp. One breath. Then several tonnes of municipal equipment. | `res://scripts/levels/PressLine.gd:214` |
| `interlude_3_opening_03` | Morrow | Dot? Still static. All right. Wait for the lamp, walk under, don't admire it. | `res://scripts/levels/PressLine.gd:216` |

### الفاصل 4: شارع الفوانيس (`interlude_4`) — 7 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `interlude_4_build_01` | Narrator | The tram shudders, lights one window at a time, and remembers its route. | `res://scripts/levels/LanternStreet.gd:71` |
| `interlude_4_build_02` | Morrow | Somebody down that street was still listening for the last one. | `res://scripts/levels/LanternStreet.gd:73` |
| `interlude_4_build_03` | Morrow | No power. Three fuse sockets, all empty. Shops keep spares. | `res://scripts/levels/LanternStreet.gd:76` |
| `interlude_4_opening_01` | Narrator | Lantern Street. The festival lamps are still up. Somebody has been keeping them lit. | `res://scripts/levels/LanternStreet.gd:218` |
| `interlude_4_opening_02` | Narrator | It has no eyes. It stops, turns its whole head, and waits for the street to make a sound. | `res://scripts/levels/LanternStreet.gd:220` |
| `interlude_4_opening_03` | Dot | Stay out of the standing water, and walk. If you must make a noise, make it somewhere you aren't - the shop bells still work. | `res://scripts/levels/LanternStreet.gd:222` |
| `interlude_4_opening_04` | Morrow | A distraction with a brass clapper. Civilised. | `res://scripts/levels/LanternStreet.gd:223` |

### الفاصل 5: قاعة الريلي (`interlude_5`) — 9 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `interlude_5_opening_01` | Narrator | The relay gallery. Everything the reservoir holds is wired through this room, and the room is still live. | `res://scripts/levels/RelayGallery.gd:150` |
| `interlude_5_opening_02` | Narrator | The blast door has not moved in years. The inspection hatch is exactly one hand wide. | `res://scripts/levels/RelayGallery.gd:152` |
| `interlude_5_opening_03` | Morrow | You know what I'm going to ask you. I know what you're going to say. Off you go. | `res://scripts/levels/RelayGallery.gd:154` |
| `interlude_5_relay_memory_01` | Narrator | A memory comes up the wire: rice in someone's hair, and a voice saying 'Don't you dare forget this.' | `res://scripts/levels/RelayGallery.gd:84` |
| `interlude_5_relay_memory_02` | Undertone | Somebody asked us to keep that one. Then they forgot they had asked. | `res://scripts/levels/RelayGallery.gd:85` |
| `interlude_5_relay_memory_03` | Narrator | A small shoe on wet stone. 'Elly? Elly.' Over and over, getting further away. | `res://scripts/levels/RelayGallery.gd:87` |
| `interlude_5_relay_memory_04` | Morrow | ...I was running. I remember I was running. | `res://scripts/levels/RelayGallery.gd:88` |
| `interlude_5_relay_memory_05` | Narrator | Eight minutes. A door held against the water with a skeleton's whole weight. A woman on the radio, crying, saying 'Come back up.' | `res://scripts/levels/RelayGallery.gd:90` |
| `interlude_5_relay_memory_06` | Undertone | You did not leave. That is why there was nothing left of you to leave with. | `res://scripts/levels/RelayGallery.gd:91` |

### غرفة الجرس — الفصل 5 جزء 3 (`bell_chamber`) — 17 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `bell_chamber_break_out_01` | Narrator | Inside the cage the voices stop arguing, and pull the same way. | `res://scripts/levels/BellChamber.gd:364` |
| `bell_chamber_break_out_02` | Narrator | The bell goes up like a thrown hat. The east channel chokes. The bell cords come down. | `res://scripts/levels/BellChamber.gd:366` |
| `bell_chamber_final_trap_01` | Narrator | This time the bell holds. Inside, a great many people are talking at once. | `res://scripts/levels/BellChamber.gd:395` |
| `bell_chamber_final_trap_02` | Morrow | A bell's for calling people home. Let's see if it still works. | `res://scripts/levels/BellChamber.gd:397` |
| `bell_chamber_opening_01` | Narrator | A drowned bell, big enough to stand a tram in, hangs over a ring of brass. | `res://scripts/levels/BellChamber.gd:418` |
| `bell_chamber_opening_02` | Narrator | Under it, something that has followed every noise Morrow ever made stands up out of the floor. | `res://scripts/levels/BellChamber.gd:420` |
| `bell_chamber_opening_03` | Narrator | The Listener. All of it, this time. It has no eyes. It doesn't need them. | `res://scripts/levels/BellChamber.gd:425` |
| `bell_chamber_opening_04` | Morrow | No signal, no Dot. All right. It hears. So the trick is what it hears. | `res://scripts/levels/BellChamber.gd:428` |
| `bell_chamber_ring_01` | Narrator | One long note. The voices stop talking over one another to listen to it. | `res://scripts/levels/BellChamber.gd:407` |
| `bell_chamber_ring_02` | Narrator | It folds itself down under the brass, the way people sit when they have been walking a long time. | `res://scripts/levels/BellChamber.gd:409` |
| `bell_chamber_ring_03` | Morrow | Stay there. Someone will come and ask your names. Properly, this time. | `res://scripts/levels/BellChamber.gd:411` |
| `bell_chamber_sluice_opened_01` | Morrow | Winch is turning. No cords left, though. If it wants a noise under that bell, it'll have to be me. | `res://scripts/levels/BellChamber.gd:300` |
| `bell_chamber_sluice_opened_02` | Morrow | One sheet running. Stand beside that and it can't hear a thing. One more for the winch. | `res://scripts/levels/BellChamber.gd:304` |
| `bell_chamber_start_phase_three_01` | Morrow | It learns. Cords are down, east water's gone, and the winch has run out. | `res://scripts/levels/BellChamber.gd:386` |
| `bell_chamber_start_phase_three_02` | Morrow | North sluice. Then I stand on the ring, make a racket, and don't be there when it arrives. | `res://scripts/levels/BellChamber.gd:386` |
| `bell_chamber_start_phase_two_01` | Morrow | Winch is wound. And the drains are shut, naturally. | `res://scripts/levels/BellChamber.gd:325` |
| `bell_chamber_start_phase_two_02` | Morrow | Get it onto the brass ring, then pull the release. The clapper chain rings right over it. | `res://scripts/levels/BellChamber.gd:325` |

### مشاهد النهاية قبل الإبيلوج (`ch6_endings`) — 6 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `ch6_endings_ending_preserve_01` | Narrator | The Undertone draws itself together, smaller, and waits to be asked. | `res://scripts/levels/Scenes.gd:244` |
| `ch6_endings_ending_preserve_02` | Morrow | You keep it. They ask. You answer. One voice at a time. | `res://scripts/levels/Scenes.gd:245` |
| `ch6_endings_ending_purge_01` | Narrator | The water goes still. Then it goes grey. | `res://scripts/levels/Scenes.gd:247` |
| `ch6_endings_ending_purge_02` | Morrow | ...I'm sorry. | `res://scripts/levels/Scenes.gd:252` |
| `ch6_endings_ending_return_01` | Narrator | Morrow opens the first sluice a quarter turn. Light climbs the pipes toward the sleeping city. | `res://scripts/levels/Scenes.gd:231` |
| `ch6_endings_ending_return_02` | Morrow | Slowly, then. Nobody gets drowned in their own life. | `res://scripts/levels/Scenes.gd:242` |

### مقدمة اللعبة (`opening`) — 4 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `opening_opening_01` | Narrator | Rain falls over Brindlewick. Festival banners hang across the streets. | `res://scripts/levels/Endings.gd:8` |
| `opening_opening_02` | Radio | Leave yesterday behind at the Night of Clear Waters! | `res://scripts/levels/Endings.gd:9` |
| `opening_opening_03` | Radio | BRINDLEWICK: NOTHING TROUBLES US FOR LONG. | `res://scripts/levels/Endings.gd:10` |
| `opening_opening_04` | Narrator | Below the streets, someone has to keep it all flowing. Tonight, as every night, that is Morrow. | `res://scripts/levels/Endings.gd:11` |

### الإبيلوج والنهايات (`epilogue`) — 19 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `epilogue_epilogue_preserve_01` | Narrator | Morrow isolates the reservoir and runs one safe line to a speaker. The Undertone will hold what it holds until someone asks. | `res://scripts/levels/Endings.gd:27` |
| `epilogue_epilogue_preserve_02` | Narrator | A new municipal office opens: MEMORY INQUIRIES AND RETURNS. There is, of course, a queue. | `res://scripts/levels/Endings.gd:28` |
| `epilogue_epilogue_preserve_03` | Narrator | Pip sleeps on the reception desk. The Undertone answers questions through a speaker, cautiously learning to speak as one voice. | `res://scripts/levels/Endings.gd:29` |
| `epilogue_epilogue_purge_01` | Narrator | Morrow turns the purge key. The Undertone does not scream. | `res://scripts/levels/Endings.gd:33` |
| `epilogue_epilogue_purge_02` | Undertone | Was any of it real? | `res://scripts/levels/Endings.gd:34` |
| `epilogue_epilogue_purge_03` | Narrator | Morrow cannot answer before the water goes still. | `res://scripts/levels/Endings.gd:35` |
| `epilogue_epilogue_purge_04` | Narrator | Brindlewick celebrates another cheerful festival. Dot leaves the sanitation department. | `res://scripts/levels/Endings.gd:36` |
| `epilogue_epilogue_purge_05` | Narrator | Morrow continues working. He keeps a child's red shoe in his locker. | `res://scripts/levels/Endings.gd:37` |
| `epilogue_epilogue_return_01` | Narrator | Morrow opens the sluices a quarter turn at a time. The memories go home in a slow wave. | `res://scripts/levels/Endings.gd:19` |
| `epilogue_epilogue_return_02` | Undertone | Will they remember us? | `res://scripts/levels/Endings.gd:20` |
| `epilogue_epilogue_return_03` | Morrow | They'll remember enough to begin. | `res://scripts/levels/Endings.gd:21` |
| `epilogue_epilogue_return_04` | Narrator | Months later, public hearings take place. Dot runs a support line. Vale faces investigation. | `res://scripts/levels/Endings.gd:22` |
| `epilogue_epilogue_return_05` | Narrator | There is grief, and anger, and a great deal of paperwork. Morrow repairs a surface fountain while people leave flowers nearby. | `res://scripts/levels/Endings.gd:23` |
| `epilogue_job_epilogue_01` | Narrator | The depot light Morrow replaced burns through every night shift. | `res://scripts/autoload/Game.gd:55` |
| `epilogue_job_epilogue_02` | Narrator | Lantern Junction stays dry. Somebody has chalked a little skull on the pipe. | `res://scripts/autoload/Game.gd:56` |
| `epilogue_job_epilogue_03` | Narrator | The Floodworks turbines hum evenly for the first time in years. | `res://scripts/autoload/Game.gd:57` |
| `epilogue_job_epilogue_04` | Narrator | An old tram signal blinks green beneath the city, waiting for no one, happily. | `res://scripts/autoload/Game.gd:58` |
| `epilogue_job_epilogue_05` | Narrator | The plant intercom now carries one rule: ask first. | `res://scripts/autoload/Game.gd:59` |
| `epilogue_job_epilogue_06` | Narrator | Deep below, a yellow lamp marks the way back. | `res://scripts/autoload/Game.gd:60` |

### التنويهات (`credits`) — مقطع واحد

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `credits_credits_01` | Narrator | Morrow finishes his shift knowing who he was, and choosing who he wants to be. | `res://scripts/levels/Endings.gd:50` |

### نظام اللعبة وربط المسارات (`system`) — 5 مقاطع

| ID | المتكلم | النص الإنجليزي | المصدر |
|---|---|---|---|
| `system_interlock_01` | Dot *(variant: ch1)* | Not yet. The interlock on that route is still shut - deal with lantern district pressure first. I've marked it. | `res://scripts/Main.gd:140` |
| `system_interlock_02` | Dot *(variant: ch2)* | Not yet. The interlock on that route is still shut - deal with the float works first. I've marked it. | `res://scripts/Main.gd:140` |
| `system_interlock_03` | Dot *(variant: ch3)* | Not yet. The interlock on that route is still shut - deal with relay store first. I've marked it. | `res://scripts/Main.gd:140` |
| `system_interlock_04` | Dot *(variant: ch4)* | Not yet. The interlock on that route is still shut - deal with the lamp ward first. I've marked it. | `res://scripts/Main.gd:140` |
| `system_interlock_05` | Dot *(variant: ch5)* | Not yet. The interlock on that route is still shut - deal with the echo archive first. I've marked it. | `res://scripts/Main.gd:140` |

## روايات journal اختيارية

هذه النصوص مخزنة في الـ journal، وليست كل واحدة تظهر كـ subtitle. ملفات OGG الاختيارية مركّبة، لكنها تُشغّل صراحة فقط عند تفعيل narration للـ journal (`allow_optional=true`).

| ID | النص | المصدر |
|---|---|---|
| `journal_01` | A child laughing. Then someone calling, again and again: 'Elly? Elly.' | `res://scripts/levels/Ch1.gd:211` |
| `journal_02` | Second set of pipes, labelled RECOLLECTION RETURN. Not to appear on public sewer maps. - by order, A.V. | `res://scripts/levels/Ch2.gd:169` |
| `journal_03` | Echoes interfere with radio signals. A true municipal transmitter reads: low steady, middle pulsing, high silent. Trust the pattern, not the voice. | `res://scripts/levels/Ch3.gd:83` |
| `journal_04` | A living man with a chipped front tooth stands beside a younger Dot outside the Quiet Plant. 'MORROW BELL - SENIOR MAINTENANCE ENGINEER.' | `res://scripts/levels/Ch3.gd:185` |
| `journal_05` | Citizens once volunteered to have traumatic memories removed. Under Order 14 the programme was extended for the public good. Consent is assumed. | `res://scripts/levels/Ch4.gd:212` |
| `journal_06` | Seven names on a drowned wall. The fourth is M. BELL. Beneath it, scratched later: 'He went back. - D.W.' | `res://scripts/levels/Cistern.gd:154` |
| `journal_07` | A pay slip for M. BELL, Float Works, night rate. Pencilled on the back: 'Taught the new lad to let the water do the carrying.' | `res://scripts/levels/annex/FloatWorks.gd:72` |
| `journal_08` | A night ledger. 'Lamps stay lit for the sleepers. M.B. says they are not sleepers, they are waiting.' | `res://scripts/levels/annex/LampWard.gd:70` |
| `journal_09` | A girl counting to ten, then: 'You stand there, and I'll be you, and you can go.' A man laughs. It is Morrow's laugh. | `res://scripts/levels/annex/EchoArchive.gd:120` |

## أسطر واجهة لا تحتاج دبلجة

| المصدر | النص | السبب |
|---|---|---|
| `res://scripts/levels/Ch1.gd:98` | Press [%s] to recall your hand. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch1.gd:203` | DETACHABLE HAND unlocked. Use the marked port. Crawl past the fan and pull the latch. Morrow's body stays where it is. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch2.gd:77` | PRESSURE HOSE unlocked. Connect at a blue service outlet, then aim and use. 12 metre reach. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch3.gd:84` | RESONANCE TUNER unlocked. Select it with [%s] and stand near a speaker. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch3.gd:104` | Tuner check: stand here with the tuner selected. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch4.gd:96` | SEALANT GUN unlocked. Six charges, refilled at any maintenance station. Aim at marked cracks and fire. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch4.gd:96` | Sealing a marked water channel keeps the Undertone out for thirty seconds. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch5.gd:105` | Task one of three done. The walkway rises out of the black water. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch5.gd:116` | Task two of three done. The ladder swings free. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Ch5.gd:123` | Task three of three done. With the rupture sealed, the dry route drains clear. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Prologue.gd:106` | Hard hat equipped. Pipe wrench equipped. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Prologue.gd:106` | Press [%s] to toggle the helmet lamp. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Prologue.gd:106` | Mouse or right stick looks around; [%s] opens your journal. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Prologue.gd:106` | If something comes at him: hold [%s] to guard with the wrench, [%s] to dodge. A ragpicker that means trouble pulls its coats up and swallows a blow: strike while they hang open. Running is usually better. | UI instruction, unlock, or puzzle status; no dialogue recording required. |
| `res://scripts/levels/Endings.gd:49` | Outcome: {outcome}<br>Optional memories discovered: {collected} of 18<br>Maintenance jobs completed: {jobs} of 6<br>Pip: rescued | Dynamic credits/statistics card; no fixed voice line. Add a narrator template only if desired. |

## ملاحظات الإنتاج

1. سجّل masters بصيغة WAV أحادية 48 kHz، وصدّر OGG Vorbis للتشغيل في Godot.
2. اترك مسافة قصيرة بعد آخر كلمة لتجنب قطع التنفس؛ لا تضف موسيقى خلفية لأن المشروع الحالي بلا موسيقى.
3. Dot في الراديو تحصل على فلتر خفيف فقط؛ مشاهد مكتبها تكون قريبة وجافة.
4. Undertone يحتاج طبقات قابل للفهم، وليس مجرد whisper الحالي.
5. Dot? في الفصل 3 هي تقليد مزيف، وليست Dot الحقيقية.
6. الأصوات غير المحددة في `Echo:` تُركت `Unknown echo` عمدًا؛ لا تخمّن هويتها.
7. تم إضافة dialogue player/loading إلى `Sfx.gd`: يوقف الصوت السابق عند تغيير السطر، ويمنع ازدواج TTS، ويراعي مدة التسجيل. ملفات journal الاختيارية لا تُشغّل تلقائيًا.
