extends RefCounted
# نصوص اللعبة كلها هنا، لتسهيل المراجعة وإضافة لغات لاحقاً

const Actions = preload("res://game/actions.gd")

# ---------- أزرار اللعب ----------
const ACTIONS: Dictionary = {
	Actions.DODGE: "تم كشفك!", Actions.CATCH: "أمسكه", Actions.INSPECT: "فحص",
	Actions.HIDE: "اختبئ", Actions.LEAVE: "اخرج",
	Actions.REPAIR: "شغّل", Actions.SABOTAGE: "خرّب",
}
const CROUCH: String = "انحنِ"
const STAND: String = "قف"
const NEXT: String = "التالي"
const LISTEN: String = "أنصت"

# ---------- القائمة الرئيسية ----------
const HOST: String = "إنشاء غرفة"
const JOIN: String = "انضمام"
const IP_HINT: String = "عنوان المضيف"
const TITLE: String = "مطاردة الظلال"
const SUBTITLE: String = "اختبئ… فالظل يبحث عنك"
const SOLO_VICTIM: String = "أنا الناجي"
const SOLO_HUNTER: String = "أنا الصياد"
const WALLET: String = "المستوى %d  •  %d عملة"
const STAT_ROUNDS: String = "جولة"
const STAT_ESCAPES: String = "نجاة"
const STAT_CATCHES: String = "قبض"
const SETTINGS: String = "الإعدادات"
const BOT_VICTIMS: String = "الناجون: %d"
const ROUNDS: String = "الجولات: %s"
const ALL_ROUNDS: String = "الكل"
const DEFAULT_NAME: String = "لاعب"
const WITH_FRIENDS: String = "مع الأصدقاء"
const SOLO: String = "لعب فردي"

# ---------- المهام ----------
const MISSIONS: String = "المهام"
const FREE_PLAY: String = "جولة حرة"
const YOU_HUNTER: String = "أنت الصياد"
const YOU_VICTIM: String = "أنت الناجي"
const CHAPTER_ONE: String = "الفصل الأول  •  سهل"
const PLAY: String = "ابدأ"
const LOCKED: String = "مقفلة"
const MORE_MISSIONS: String = "مهام وخرائط جديدة قريباً"
const NEXT_CHAPTER: String = "الفصل التالي قريباً"
const MISSION_DONE: String = "نجحت المرحلة!"
const MISSION_FAILED: String = "لم تنجح المرحلة"
const STARS_COINS: String = "نجوم جديدة: +%d عملة"
const NEXT_LEVEL: String = "المرحلة التالية"
const RETRY: String = "أعد المحاولة"
const TO_MISSIONS: String = "صفحة المهام"
const GOALS: Dictionary = {
	"escape": "انجُ", "fast_escape": "انجُ قبل منتصف الوقت", "items": "التقط %d قطع",
	"unseen": "لا تدعه يكشفك", "catch": "اقبض على %d", "fast_catch": "اقبض على الجميع قبل منتصف الوقت",
}


static func goal(entry: Array) -> String:
	var text: String = GOALS[entry[0]]
	return text % entry[1] if "%d" in text else text

# ---------- الأصدقاء ----------
const MY_FRIENDS: String = "أصدقائي (%d)"
const FRIENDS: String = "أصدقائي"
const NO_FRIENDS: String = "لا أصدقاء بعد.\nالعبوا في غرفة واحدة ثم اضغط «أضف» بجانب اسم صديقك"
const MY_ID: String = "رقمك: %s"
const GAMES_TOGETHER: String = "جولات معاً: %d"
const REMOVE: String = "حذف"
const CONFIRM_REMOVE: String = "تأكيد الحذف؟"
const ADD_FRIEND: String = "أضف %s"
const REQUEST_SENT: String = "أُرسل الطلب إلى %s"
const IS_FRIEND: String = "صديقك %s ✓"
const FRIEND_REQUEST: String = "%s يريد أن يضيفك صديقاً"
const ACCEPT: String = "قبول"
const DECLINE: String = "رفض"
const NOW_FRIENDS: String = "أصبحت و%s صديقين"
const DECLINED: String = "لم يُقبل طلبك الآن"
const FRIEND_ROOM: String = "★ غرفة صديقك %s\n(%d لاعب)"

# ---------- الصفحات ----------
const MY_PROFILE: String = "ملفي"
const COLLECTION: String = "المخزن"
const STORE: String = "المتجر"
const BACK: String = "رجوع"
const COINS: String = "رصيدك: %d عملة"
const LEVEL: String = "المستوى %d"
const LEVEL_PROGRESS: String = "%d من %d نقطة للمستوى التالي"
const STAT_POINTS: String = "مجموع النقاط"
const STAT_MATCHES: String = "مباراة"
const STAT_WINS: String = "فوز"
const ACHIEVEMENTS: String = "الإنجازات %d / %d"
const AS_VICTIM: String = "الناجي"
const AS_HUNTER: String = "الصياد"
const NEXT_LOOK: String = "غيّر الشكل"
const VICTIM_LOOKS: String = "شخصيات الناجي"
const HUNTER_LOOKS: String = "شخصيات الصياد"
const PRICE: String = "%d عملة"
const BUY: String = "اشترِ بـ %d عملة"
const NEED_COINS: String = "تنقصك %d عملة"
const DRAG_TO_TURN: String = "اسحب على الشخصية لتدويرها"
const CONFIRM_BUY: String = "تشتري هذه الشخصية بـ %d عملة؟"
const CONFIRM: String = "تأكيد"
const CANCEL: String = "إلغاء"
const ALL_LOOKS: String = "كل الشخصيات"
const MAP_CHOICE: String = "الخريطة: %s"
const RANDOM_MAP: String = "عشوائية"
const MUSIC: String = "الموسيقى: %s"
const EQUIP: String = "البسه"
const EQUIPPED: String = "تلبسه الآن"
const OWNED: String = "تملكه"
const COLLECTION_HINT: String = "ما تلتقطه أثناء الجولات يُحفظ هنا"
const UNKNOWN_ITEM: String = "؟؟؟"
const NOT_FOUND: String = "لم تُكتشف بعد"
const RARE: String = "نادرة"

# ---------- تعلّم اللعب ----------
const LEARN: String = "تعلّم اللعب"
const LEARN_VICTIM: String = "دروس الناجي"
const LEARN_HUNTER: String = "دروس الصياد"
const SKIP_TRAINING: String = "تخطي التدريب"
const TO_MENU: String = "القائمة الرئيسية"
const WELL_DONE: String = "أحسنت! أتممت التدريب 🎉"
const TRAINING_REWARD: String = "أحسنت! مكافأتك %d عملة"
const TRY_AGAIN: String = "فاتك! انتظر «تم كشفك!» واضغطه بسرعة"
const VICTIM_STEPS: Array = [
	"اسحب يسار الشاشة لتتحرك، ويمينها لتنظر",
	"اضغط زر الانحناء وامشِ: خطواتك تصير صامتة",
	"اذهب إلى السهم واضغط «اختبئ»",
	"اضغط «اخرج» حين يأمن الطريق",
	"الصياد قادم! حين يظهر «تم كشفك!» اضغطه فوراً",
	"المفتاح ملقى على الأرض عند السهم، امشِ فوقه",
	"ادخل المربع الأخضر لتنجو",
]
const HUNTER_STEPS: Array = [
	"اقترب من السهم حتى يضيء مصباحك الناجي",
	"اضغط «أنصت» ثم انظر الخريطة: يظهر من ليس مختبئاً",
	"اقترب من الناجي واضغط «أمسكه»",
	"أحدهم مختبئ عند السهم: اقترب واضغط «فحص»",
]

# ---------- الاتصال ----------
const HOST_FAILED: String = "تعذر إنشاء الغرفة"
const YOUR_ADDRESS: String = "عنوانك: %s"
const UNKNOWN_ADDRESS: String = "غير معروف"
const BAD_ADDRESS: String = "اكتب عنواناً صحيحاً"
const JOIN_FAILED: String = "تعذر الاتصال"
const CONNECTING: String = "جاري الاتصال..."
const CONNECTED: String = "متصل"
const CONNECTION_FAILED: String = "فشل الاتصال: تأكد من الشبكة، أو انتظر انتهاء الجولة الحالية"
const HOST_LEFT: String = "انقطع الاتصال بالمضيف"
const PLAYER_LEFT: String = "غادر %s"
const WAITING_FOR: String = "بانتظار %s...\nالجولة متوقفة مؤقتاً"
const WEAK_LINK: String = "اتصالك ضعيف...\nالجولة متوقفة مؤقتاً"
const HOST_PLAYER: String = "المضيف"
const THE_HUNTER: String = "الصياد"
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
const LEAVE_PENALTY: String = "خروج (تخسر %d نقطة)"
const LEAVE_FREE: String = "خروج دون خصم"
const END_ROUND: String = "إنهاء الجولة"
const SENSITIVITY: String = "حساسية الكاميرا: %s"
const SENSITIVITY_LEVELS: Array = ["منخفضة", "متوسطة", "عالية"]
const SOUND: String = "الصوت: %s"
const SOUND_LEVELS: Array = ["كامل", "هادئ (غرفة واحدة)", "مغلق"]
const VIBRATION: String = "الاهتزاز: %s"
const ON: String = "يعمل"
const OFF: String = "مغلق"
const HUNTER_HELP: String = "اقبض عليهم قبل أن ينجوا"
const VICTIM_HELP: String = "اختبئ، ثم ابحث عن مفتاح على الأرض"

# ---------- أثناء الجولة ----------
const SURVIVE_FIRST: String = "اختبئ! المولدات بعد %d"
const GENERATORS_SOON: String = "المولدات بعد %d"
const GENERATORS_NOW: String = "ظهرت المولدات! اضغط مطولاً لتشغيلها"
const GENERATORS_HUNTER: String = "ظهرت المولدات! خرّب ما يشغّلونه"
const RUN_GENERATORS: String = "المولدات %d من %d"
const GENERATORS_COUNT: String = "العاملة %d من %d"
const SABOTAGE_WAIT: String = "  •  التخريب بعد %d"
const GENERATOR_ON: String = "اشتغل مولد! %d من %d"
const GENERATOR_BROKEN: String = "تعطل مولد! ظهر غيره في مكان آخر"
const ZONE_OPENED: String = "فُتحت المنطقة الآمنة!"
const ZONE_SHUT: String = "أُغلقت المنطقة، ستظهر في مكان آخر"
const ZONE_TIME: String = "المنطقة مفتوحة! %d"
const ZONE_NEXT: String = "المنطقة تظهر بعد %d"
const HUNTER_HELP_GEN: String = "اقبض عليهم، وخرّب مولداتهم"
const VICTIM_HELP_GEN: String = "اختبئ، ثم شغّلوا المولدات لتفتح المنطقة الآمنة"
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
const HIDDEN_NEAR: String = "أحدهم مختبئ بالقرب منك"
const TARGET_NEAR: String = "هناك من يتحرك بالقرب"
const EMPTY_SPOT: String = "لا أحد هنا!"
const LUNGE: String = "انقضاض!"
const SLAP: String = "صفعة! آآآه! 👋"
const CAUGHT: String = "تم القبض!"
const KEYS_APPEARED: String = "ظهرت المفاتيح!"
const KEYS_APPEARED_HUNTER: String = "ظهرت المفاتيح! سيخرجون للبحث عنها"
const KEY_TAKEN: String = "أخذت المفتاح! منطقتك تظهر بعد قليل"
const WAIT_ZONE: String = "انتظر ظهور منطقتك"
const ZONE_MOVED: String = "انتقلت منطقتك الآمنة!"
const ZONE_APPEARED: String = "ظهرت منطقتك الآمنة!"
const REACHED_SAFETY: String = "وصل ناجٍ إلى الأمان!"
const FINAL_PHASE: String = "آخر 30 ثانية!"
const FOUND_RARE: String = "تحفة نادرة: %s! ✨"
const ONE_ITEM: String = "+1 غرض"

# ---------- النتائج ----------
const HUNTER_LEFT: String = "انسحب الصياد!"
const TIME_UP: String = "انتهى الوقت! %s"
const VICTIMS_LEFT: String = "انسحب الناجون!"
const HUNTER_WINS: String = "فاز الصياد!"
const VICTIM_ESCAPED: String = "تمت النجاة!"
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
