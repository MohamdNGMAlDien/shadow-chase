extends RefCounted
# نصوص اللعبة كلها هنا، لتسهيل المراجعة وإضافة لغات لاحقاً

const Actions = preload("res://game/actions.gd")

# ---------- أزرار اللعب ----------
const ACTIONS: Dictionary = {
	Actions.DODGE: "تم كشفك!", Actions.CATCH: "أمسكه", Actions.INSPECT: "فحص",
	Actions.HIDE: "اختبئ", Actions.LEAVE: "اخرج",
}
const CROUCH: String = "انحنِ"
const STAND: String = "قف"
const NEXT: String = "التالي"
const LISTEN: String = "أنصت"

# ---------- القائمة الرئيسية ----------
const HOST: String = "إنشاء غرفة"
const JOIN: String = "انضمام"
const IP_HINT: String = "عنوان المضيف مثل 192.168.43.1"
const TITLE: String = "مطاردة الظلال"
const SUBTITLE: String = "اختبئ… فالظل يبحث عنك"
const SOLO_VICTIM: String = "تدرّب كضحية"
const SOLO_HUNTER: String = "تدرّب كصياد"
const WALLET: String = "%d عملة  •  %d نقطة  •  %d قط ذهبي"
const STAT_ROUNDS: String = "جولة"
const STAT_ESCAPES: String = "نجاة"
const STAT_CATCHES: String = "قبض"
const SETTINGS: String = "الإعدادات"
const BOT_VICTIMS: String = "الضحايا: %d"
const ROUNDS: String = "الجولات: %s"
const ALL_ROUNDS: String = "الكل"
const DEFAULT_NAME: String = "لاعب"

# ---------- الاتصال ----------
const HOST_FAILED: String = "تعذر إنشاء الغرفة"
const YOUR_ADDRESS: String = "عنوانك: %s"
const UNKNOWN_ADDRESS: String = "غير معروف"
const BAD_ADDRESS: String = "اكتب عنواناً صحيحاً"
const JOIN_FAILED: String = "تعذر الاتصال"
const CONNECTING: String = "جاري الاتصال..."
const CONNECTED: String = "متصل"
const CONNECTION_FAILED: String = "فشل الاتصال، تأكد من العنوان والشبكة"
const SEARCHING: String = "جار البحث عن غرف..."
const ROOMS: String = "غرف قريبة:"
const JOIN_ROOM: String = "انضم إلى غرفة %s\n(%d لاعب)"

# ---------- غرفة الانتظار ----------
const LOBBY_TITLE: String = "غرفة الانتظار: %d من %d"
const LOBBY_HOST: String = " (المضيف)"
const LOBBY_YOU: String = " — أنت"
const LOBBY_NEED_PLAYER: String = "بانتظار انضمام لاعب آخر..."
const LOBBY_WAIT_HOST: String = "بانتظار المضيف ليبدأ المطاردة"
const WAIT_PLAYER: String = "انتظر انضمام لاعب آخر"
const WAIT_ANOTHER: String = "انتظر لاعباً آخر"
const BOT_NAME: String = "روبوت %d"

# ---------- أزرار الشاشة والقائمة ----------
const START: String = "ابدأ المطاردة"
const EXIT: String = "خروج"
const REMATCH: String = "جولة جديدة مع تبديل الأدوار"
const NEXT_ROUND: String = "الجولة التالية (تبديل الأدوار)"
const NEW_MATCH: String = "مباراة جديدة"
const MENU: String = "القائمة"
const RESUME: String = "متابعة"
const LEAVE_GAME: String = "خروج من اللعبة"
const SENSITIVITY: String = "حساسية الكاميرا: %s"
const SENSITIVITY_LEVELS: Array = ["منخفضة", "متوسطة", "عالية"]
const SOUND: String = "الصوت: %s"
const SOUND_LEVELS: Array = ["كامل", "هادئ (غرفة واحدة)", "مغلق"]
const VIBRATION: String = "الاهتزاز: %s"
const ON: String = "يعمل"
const OFF: String = "مغلق"
const HUNTER_HELP: String = "أنت الصياد\nاقبض على الضحايا قبل وصولهم إلى مناطقهم الآمنة\nاقترب ثم «أمسكه»، و«فحص» للمخابئ\n«أنصت» يكشف على الخريطة من ليس في مخبأ"
const VICTIM_HELP: String = "أنت الضحية\nاختبئ الآن، وحين تظهر المفاتيح التقط واحداً\nثم اذهب إلى الضوء الأخضر لتنجو\nانحنِ لتمشي بصمت، واضغط «تم كشفك!» فور ظهوره"

# ---------- أثناء الجولة ----------
const MAP_NAME: String = "الخريطة: %s"
const HUNTER_WAITS: String = "انتظر... %d"
const HIDE_NOW: String = "اختبئ! الصياد ينطلق بعد %d"
const LEFT_OF: String = "باقٍ %d من %d"
const YOU_ARE_SAFE: String = "أنت في أمان"
const GO_TO_LIGHT: String = "اذهب إلى الضوء الأخضر"
const TAKE_KEY: String = "التقط مفتاحاً"
const SPECTATING: String = "تتابع: %s"
const HUNTER: String = "الصياد"
const LISTENING: String = "تنصت..."
const HUNTER_LISTENS: String = "الصياد ينصت! اختبئ!"
const HE_SEES_YOU_ON_MAP: String = "إنه يراك على الخريطة!"
const HE_SAW_YOU: String = "رآك!"
const BREATH_NEAR: String = "تسمع نَفَساً قريباً..."
const TARGET_NEAR: String = "هناك هدف قريب!"
const EMPTY_SPOT: String = "لا أحد هنا!"
const LUNGE: String = "انقضاض!"
const SLAP: String = "صفعة! آآآه! 👋"
const CAUGHT: String = "تم القبض!"
const KEYS_APPEARED: String = "ظهرت المفاتيح!"
const KEYS_APPEARED_HUNTER: String = "ظهرت المفاتيح! سيخرجون للبحث عنها"
const ZONE_APPEARED: String = "ظهرت منطقتك الآمنة!"
const REACHED_SAFETY: String = "وصلت ضحية إلى الأمان!"
const FINAL_PHASE: String = "آخر 30 ثانية!"
const GOLDEN_CAT: String = "وجدت القط الذهبي! 🐈"
const ONE_ITEM: String = "+1 غرض"

# ---------- النتائج ----------
const HUNTER_LEFT: String = "انسحب الصياد!"
const TIME_UP: String = "انتهى الوقت! %s"
const HUNTER_WINS: String = "فاز الصياد!"
const VICTIM_ESCAPED: String = "نجت الضحية!"
const SOME_ESCAPED: String = "انتهت الجولة: نجا %d من %d"
const SCORE_CATCHES: String = "القبض %d من %d: +%d"
const SCORE_SWEEP: String = "لم ينجُ أحد: +%d"
const SCORE_ESCAPE: String = "الوصول للأمان: +%d"
const SCORE_ITEMS: String = "الأغراض: +%d"
const SCORE_ITEMS_HALF: String = "الأغراض: +%d (النصف)"
const SCORE_DODGES: String = "الإفلات: +%d"
const MATCH_OVER: String = "انتهت المباراة!"
const ROUND_OF: String = "الجولة %d من %d"
const YOUR_ROUND: String = "جولتك: %d نقطة"
const TIE: String = "تعادل!"
const WINNER: String = "الفائز: %s 🏆"
