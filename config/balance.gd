extends RefCounted
# كل أرقام التوازن في مكان واحد. غيّرها هنا ثم شغّل ci/tests.gd

# ---------- اللاعبون ----------
const MAX_VICTIMS: int = 8
const DEFAULT_BOT_VICTIMS: int = 4
const ROUND_CHOICES: Array = [0, 1, 3, 5]   # 0: كل لاعب صياد مرة
const REACH: float = 1.3                    # مسافة استخدام المخبأ

# ---------- الحركة ----------
const SPEED: float = 3.6
const HUNTER_SPEED: float = 4.0
const BOT_SPEED: float = 3.3
const CROUCH_SPEED: float = 1.8
const ACCELERATION: float = 7.0    # قلّلها لحركة أثقل
const BRAKING: float = 10.0
const TURN_RATE: float = 6.0

# ---------- الاتصال ----------
const PING_EVERY: float = 0.5
const SILENCE_MS: int = 2500       # صمت بعده تتوقف الجولة للانتظار
const FREE_EXIT_AFTER: float = 20.0  # بعد هذا الانتظار للصياد أو المضيف يخرج من شاء بلا خصم
const QUIT_PENALTY: int = 20         # نقاط تُخصم ممن يغادر الجولة بلا سبب
const DROP_MIN_MS: int = 30000     # لا يُعد منقطعاً قبلها
const DROP_MAX_MS: int = 45000

# ---------- زمن الجولة ----------
const HIDE_SECONDS_ONLINE: float = 20.0
const HIDE_SECONDS_SOLO: float = 10.0
const FINAL_SECONDS: float = 30.0
const KEY_DELAY: float = 15.0      # بعد انطلاق الصياد

# ---------- القبض والإفلات ----------
const DODGE_WINDOW: float = 1.2    # مهلة زر «تم كشفك!»
const TOLERANCE: float = 0.15      # سماحية تأخر الشبكة
const CATCH_DISTANCE: float = 1.5
const STUN: float = 1.5
const BOOST: float = 2.0

# ---------- الرؤية والإنصات ----------
const VIEW_RANGE: float = 10.0     # مدى المصباح
const VIEW_ANGLE: float = 36.0     # نصف زاوية المصباح بالدرجات
const CLOSE_SIGHT: float = 1.5     # ما يراه حوله خارج الضوء
const LISTEN_FIRST: float = 10.0   # أول إنصات في الجولة
const LISTEN_WARNING: float = 1.5  # مهلة للضحايا قبل ظهورهم، والصياد ثابت
const LISTEN_SHOW: float = 2.0

const STAR_COINS: int = 10         # عملات كل نجمة جديدة في المهام
# صعوبة المهام: ما لم يذكر هنا يبقى على قيمته العادية
const DIFFICULTY: Dictionary = {
	"easy": {"pace": 0.82, "sight": 7.0, "dodge_window": 1.8, "listen": 1.4, "hide": 15.0, "bot_dodge": 0.35, "keys_at": 0.5},
}
const TRAINING_REWARD: int = 20    # عملات أول إتمام لكل تدريب
const ZONE_DELAY: float = 10.0     # بين أخذ المفتاح وظهور المنطقة
const ZONE_MOVE: float = 30.0      # تنتقل المنطقة كل هذه المدة، ولا تنتقل في آخر الجولة
# ---------- المولدات (الخرائط التي فيها generators) ----------
const GEN_DELAY: float = 90.0      # بعد انطلاق الصياد: اختباء وهروب فقط
const GEN_TIME: float = 6.0        # ضغط متواصل لتشغيل مولد، ويُحفظ التقدم
const GEN_REACH: float = 1.7
const GEN_HEARD: float = 22.0      # مسافة سماع الصياد للمولد
const GEN_FINAL: float = 60.0      # في آخر الجولة تفتح المنطقة على أي حال
const SAB_TIME: float = 3.0
const SAB_COOLDOWN: float = 30.0
const ZONE_OPEN: float = 30.0
const ZONE_CLOSED: float = 10.0
const ZONE_HALF := Vector2(0.9, 0.7)   # نصف مستطيل المنطقة الآمنة

# ---------- الأغراض والمناطق ----------
const MIN_ITEMS: int = 6
const GOLDEN_CHANCE: float = 0.25
const PICK_DISTANCE: float = 0.9
const MIN_ZONE_WALK: int = 16      # أقل مسافة مشي بين المفتاح والمنطقة

# ---------- النقاط ----------
const HUNTER_CATCH_POOL: int = 80  # تُضرب في نسبة المقبوض عليهم
const HUNTER_SWEEP: int = 20       # لم ينجُ أحد
const ESCAPE_POINTS: int = 30
const ITEM_POINTS: int = 10
const GOLDEN_POINTS: int = 20
const DODGE_POINTS: int = 5
const POINTS_PER_COIN: int = 10


# ---------- ما يتغير مع عدد الضحايا ----------

static func round_seconds(victims: int) -> float:
	if victims >= 6:
		return 300.0
	return 240.0 if victims >= 4 else 180.0


static func listen_cooldown(victims: int) -> float:
	if victims >= 6:
		return 15.0
	return 20.0 if victims >= 4 else 25.0


static func extra_hiding(victims: int) -> int:
	if victims >= 6:
		return 4
	return 2 if victims >= 4 else 0


static func item_count(victims: int, available: int) -> int:
	return mini(maxi(MIN_ITEMS, victims + 3), available)


static func generators_needed(victims: int) -> int:
	if victims >= 6:
		return 4
	return 3 if victims >= 3 else 2
