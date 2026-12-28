# Game-skeleton-game — Last Shift Below

مستودع عام (Public) لهيكل لعبة **`Last Shift Below`** — لعبة مغامرات رعب وبقاء
لمنظور الشخص الثالث مبنية بـ **Godot 4.4** (GDScript)، إضافة إلى هيكل ويب
**React + Vite + TypeScript** في جذر المستودع.

> تم فك ضغط ملف `godot-error-and-ui-redesign (1).zip` (52,752,457 بايت،
> 676 ملفًا داخل الأرشيف) المرفوع على Google Drive ووضع ملفاته هنا،
> حتى يستطيع أي شخص تصفّح الكود وتعديله بسهولة من رابط المستودع.
> مجلد `godot/.godot/` (كاش محرّك Godot) مستثنى من Git حسب
> `godot/.gitignore` لأنه يُعاد توليده تلقائيًا عند فتح المشروع.

## محتويات المستودع

| المسار | المحتوى |
|---|---|
| `godot/` | مشروع لعبة Godot 4.4 كامل: `project.godot`، المشاهد، السكربتات (`scripts/`)، الأصول (نماذج GLB، أصوات، خطوط، مواد بصرية)، الظلال (`shaders/`)، القوالب والاختبارات (`tests/`)، ووثائق التصميم في `godot/docs/` |
| `godot/README.md` | دليل اللعبة الكامل: التشغيل، التحكّم، الاختبارات، التصدير، وسير اللعب |
| `src/` | هيكل تطبيق الويب: `main.tsx`، `App.tsx`، `index.css`، و`utils/cn.ts` |
| `index.html`، `package.json`، `vite.config.ts`، `tsconfig.json` | إعدادات تطبيق Vite/React |
| `CONTRIBUTING.md` | خطوات التعديل لأي شخص معه رابط المستودع (Fork ← تعديل ← Pull Request) |

## تشغيل لعبة Godot

1. ثبّت [Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) (النسخة العادية، ليست .NET).
2. في Godot: **Import** ← اختر `godot/project.godot` ← انتظر انتهاء الاستيراد الأول.
3. اضغط **F5** للتشغيل. (تحتاج GPU يدعم Vulkan؛ التفاصيل في `godot/README.md`).

## تشغيل تطبيق الويب

```bash
npm install
npm run dev      # http://localhost:5173
npm run build    # بناء للإنتاج في dist/
```

## التعديل على المشروع — لأي شخص معه رابط المستودع

المستودع **عام (Public)** والـ Forking مفعّل (`allow_forking: true`)، فأي شخص
معه الرابط يستطيع:

- تصفّح وتحميل الكود واستنساخه (`git clone`).
- تعديل أي ملف مباشرة من المتصفح عبر زر القلم (Edit) بعد عمل **Fork** بضغطة واحدة.
- رفع تعديله وفتح **Pull Request** ليُراجَع ويُدمج في المشروع.
- فتح Issues للإبلاغ عن الأخطاء أو اقتراح تحسينات.

الخطوات الكاملة في [`CONTRIBUTING.md`](CONTRIBUTING.md).

### حدود صلاحيات GitHub (بصراحة)

GitHub لا يدعم «الدفع المباشر المجهول لكل من معه الرابط» على المستودع الأصلي
كما في مشاركة ملفات Google Drive — فالدفع المباشر (Push) محصور بالمالك
والمتعاونين (Collaborators) الذين يضيفهم المالك، وهذا لحماية الكود من أي
شخص غريب لديه الرابط. الطريقة المفتوحة للجميع بالرابط هي Fork ثم Pull Request،
وهي الطريقة القياسية في مشاريع GitHub العامة.

إذا كنت تريد إضافة أشخاص محددين بالاسم لصلاحية الدفع المباشر:
`Settings` ← `Collaborators` ← `Add people`، أو أخبرنا بأسماء مستخدمي
GitHub الخاصة بهم.
