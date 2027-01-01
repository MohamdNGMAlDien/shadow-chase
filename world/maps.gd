extends RefCounted
# بيانات الخرائط. الخلية الواحدة متر واحد
# spots: [النوع، المكان، الاتجاه] ويُختار منها spot_count كل جولة
# covers: [المكان، الحجم] ويُختار منها cover_count كل جولة
# props: [النموذج، المكان، التدوير، حجم الحاجز أو صفر]
# areas: [المستطيل، نوع الأرض، لون الغرفة، اسمها على الخريطة المصغرة]
# windows: [المكان على وجه الجدار، اتجاهه إلى داخل الغرفة]

const HOUSE: Dictionary = {
	"name": "البيت",
	"width": 30, "depth": 28,
	"start": Vector3(14.5, 0, 23),
	"areas": [
		[Rect2i(13, 4, 3, 22), "wood", Color(0.66, 0.5, 0.3), ""], [Rect2i(16, 4, 11, 3), "wood", Color(0.66, 0.5, 0.3), ""],
		[Rect2i(4, 17, 8, 7), "carpet", Color(0.66, 0.36, 0.56), "النوم"], [Rect2i(17, 17, 9, 8), "dark", Color(0.3, 0.58, 0.44), "الصالة"],
		[Rect2i(4, 7, 8, 8), "tiles", Color(0.3, 0.6, 0.72), "المطبخ"], [Rect2i(17, 8, 8, 7), "stone", Color(0.74, 0.46, 0.22), "المخزن"],
	],
	"style": "house",
	"wall": Color(0.6, 0.52, 0.46),
	"ceiling": Color(0.24, 0.19, 0.18),
	"ambient": Color(0.52, 0.45, 0.66),
	"lamp": Color(1.0, 0.8, 0.52),
	"windows": [
		[Vector3(4, 1.7, 18.6), Vector3(1, 0, 0)], [Vector3(4, 1.7, 10), Vector3(1, 0, 0)],
		[Vector3(19.5, 1.7, 25), Vector3(0, 0, -1)], [Vector3(26, 1.7, 21.5), Vector3(-1, 0, 0)],
		[Vector3(25, 1.7, 11.3), Vector3(-1, 0, 0)], [Vector3(14.5, 1.7, 26), Vector3(0, 0, -1)],
	],
	"doors": [Rect2i(12, 19, 1, 2), Rect2i(16, 21, 1, 2), Rect2i(12, 10, 1, 2), Rect2i(20, 7, 2, 1)],
	"lamps": [Vector2(14.5, 22), Vector2(14.5, 14), Vector2(14.5, 5.5), Vector2(23, 5.5), Vector2(8, 20), Vector2(21, 21), Vector2(8, 11), Vector2(21, 11)],
	"spot_count": 7,
	"spots": [
		["bed", Vector3(4.6, 0, 20), 0.0], ["wardrobe", Vector3(4.4, 0, 22.8), PI],
		["wardrobe", Vector3(25.6, 0, 19), 0.0], ["wardrobe", Vector3(4.4, 0, 13.5), PI],
		["wardrobe", Vector3(24.6, 0, 9), 0.0], ["bed", Vector3(24.4, 0, 13), PI],
		["wardrobe", Vector3(26.6, 0, 5.5), 0.0], ["bed", Vector3(11.4, 0, 13.5), PI],
		["wardrobe", Vector3(11.6, 0, 22.5), 0.0], ["wardrobe", Vector3(25.6, 0, 23), 0.0],
	],
	"cover_count": 6,
	"covers": [
		[Vector3(8, 0, 19.5), Vector3(1.8, 2.2, 1.0)], [Vector3(8, 0, 22), Vector3(1.8, 1.2, 0.6)],
		[Vector3(23, 0, 20), Vector3(1.0, 2.2, 1.8)], [Vector3(20, 0, 22.5), Vector3(1.8, 1.2, 0.6)],
		[Vector3(21.5, 0, 11.5), Vector3(2.0, 2.2, 1.0)], [Vector3(6.5, 0, 11), Vector3(0.6, 1.2, 1.8)],
		[Vector3(15.6, 0, 10), Vector3(0.7, 1.2, 1.6)], [Vector3(22, 0, 4.4), Vector3(1.6, 1.2, 0.6)],
	],
	"props": [
		["rug_oval_A", Vector3(8, 0.01, 20.5), 0.0, Vector3.ZERO],
		["cabinet_small_decorated", Vector3(9, 0, 23.6), PI, Vector3(0.7, 1.0, 0.7)],
		["lamp_standing", Vector3(11.5, 0, 17.5), 0.0, Vector3(0.5, 1.6, 0.5)],
		["rug_rectangle_A", Vector3(21, 0.01, 19.8), 0.0, Vector3.ZERO],
		["couch_pillows", Vector3(21, 0, 17.55), 0.0, Vector3(2.0, 0.8, 1.0)],
		["table_low", Vector3(21, 0, 19.6), 0.0, Vector3(1.5, 0.35, 0.9)],
		["armchair_pillows", Vector3(18, 0, 24.4), PI, Vector3(1.2, 0.8, 1.0)],
		["cabinet_medium_decorated", Vector3(22.5, 0, 24.6), PI, Vector3(1.3, 1.2, 0.65)],
		["pictureframe_large_A", Vector3(24, 1.8, 17.05), 0.0, Vector3.ZERO],
		["cactus_medium_A", Vector3(25.5, 0, 24.5), 0.0, Vector3(0.5, 0.5, 0.5)],
		["kitchencounter_straight_A_decorated", Vector3(6, 0, 7.65), 0.0, Vector3(1.3, 0.9, 1.3)],
		["kitchencounter_sink", Vector3(7.3, 0, 7.65), 0.0, Vector3(1.3, 0.9, 1.3)],
		["stove_multi_decorated", Vector3(8.6, 0, 7.65), 0.0, Vector3(1.3, 0.9, 1.3)],
		["kitchentable_A_large_decorated", Vector3(8, 0, 11.5), 0.0, Vector3(1.9, 0.75, 1.3)],
		["chair_A_wood", Vector3(8, 0, 12.6), PI, Vector3.ZERO],
		["chair_A_wood", Vector3(8, 0, 10.4), 0.0, Vector3.ZERO],
		["crate", Vector3(17.7, 0, 8.7), 0.0, Vector3(1.3, 0.55, 1.3)],
		["crate_potatoes", Vector3(17.7, 0, 10.0), 0.0, Vector3(1.3, 0.65, 1.3)],
		["crate_tomatoes", Vector3(18.7, 0, 14.3), 0.0, Vector3(1.3, 0.6, 1.3)],
		["crate", Vector3(13.6, 0, 16), 0.0, Vector3(1.2, 0.55, 1.2)],
		["cabinet_medium_decorated", Vector3(19, 0, 4.35), 0.0, Vector3(1.3, 1.2, 0.65)],
		["pictureframe_large_A", Vector3(15.95, 1.8, 13), -PI / 2.0, Vector3.ZERO],
	],
	"key_points": [Vector3(5.5, 0, 18), Vector3(10.5, 0, 22.5), Vector3(23, 0, 22), Vector3(18.5, 0, 18.5), Vector3(10.5, 0, 9.5), Vector3(5.5, 0, 9.5), Vector3(19.5, 0, 12.5), Vector3(23, 0, 11), Vector3(25.5, 0, 4.5), Vector3(14.5, 0, 8)],
	"zone_points": [Vector3(10.5, 0, 18), Vector3(6.5, 0, 23), Vector3(24.5, 0, 24), Vector3(19.5, 0, 23.8), Vector3(10.5, 0, 8.5), Vector3(5.5, 0, 14.5), Vector3(20.5, 0, 9), Vector3(23.5, 0, 14.5), Vector3(22.5, 0, 6)],
	"item_points": [Vector3(7, 0, 18.5), Vector3(10.5, 0, 21), Vector3(18, 0, 23), Vector3(24, 0, 21.5), Vector3(5.5, 0, 9), Vector3(10.5, 0, 11), Vector3(21, 0, 14), Vector3(20, 0, 10), Vector3(14.5, 0, 12), Vector3(20, 0, 5.5), Vector3(14.5, 0, 18)],
	"search_points": [Vector3(10.5, 0, 20), Vector3(21, 0, 21.5), Vector3(5.5, 0, 12.5), Vector3(20, 0, 13), Vector3(14.5, 0, 5.5), Vector3(24, 0, 5.5), Vector3(14.5, 0, 22)],
}

const WAREHOUSE: Dictionary = {
	"name": "المستودع",
	"width": 34, "depth": 28,
	"start": Vector3(17, 0, 23.5),
	"areas": [
		[Rect2i(10, 8, 14, 13), "concrete", Color(0.42, 0.52, 0.6), "القاعة"],   # القاعة الوسطى
		[Rect2i(3, 3, 28, 3), "plate", Color(0.5, 0.5, 0.55), ""],      # الممر الشمالي
		[Rect2i(10, 22, 14, 3), "plate", Color(0.5, 0.5, 0.55), ""],    # الممر الجنوبي
		[Rect2i(2, 8, 7, 9), "concrete", Color(0.74, 0.3, 0.26), "أ"], [Rect2i(25, 8, 7, 9), "concrete", Color(0.24, 0.5, 0.76), "ب"],
		[Rect2i(2, 18, 7, 9), "concrete", Color(0.3, 0.62, 0.36), "ج"], [Rect2i(25, 18, 7, 9), "concrete", Color(0.8, 0.62, 0.18), "د"],
	],
	"style": "warehouse",
	"wall": Color(0.4, 0.46, 0.52),
	"ceiling": Color(0.13, 0.15, 0.19),
	"ambient": Color(0.4, 0.52, 0.68),
	"lamp": Color(0.86, 0.93, 1.0),
	"doors": [
		Rect2i(12, 6, 2, 2), Rect2i(20, 6, 2, 2), Rect2i(5, 6, 2, 2), Rect2i(27, 6, 2, 2),
		Rect2i(9, 11, 1, 2), Rect2i(24, 11, 1, 2), Rect2i(16, 21, 2, 1), Rect2i(9, 22, 1, 2), Rect2i(24, 22, 1, 2),
	],
	"lamps": [Vector2(13.5, 11), Vector2(20.5, 17), Vector2(8, 4.5), Vector2(26, 4.5), Vector2(17, 23.5), Vector2(5.5, 12), Vector2(28.5, 12), Vector2(17, 14)],
	"spot_count": 8,
	"spots": [
		["bed", Vector3(2.6, 0, 14), 0.0], ["wardrobe", Vector3(2.4, 0, 9.5), PI],
		["wardrobe", Vector3(31.6, 0, 9.5), 0.0], ["bed", Vector3(31.4, 0, 14.5), PI],
		["wardrobe", Vector3(2.4, 0, 20), PI], ["bed", Vector3(2.6, 0, 24.5), 0.0],
		["wardrobe", Vector3(31.6, 0, 25), 0.0], ["bed", Vector3(31.4, 0, 20.5), PI],
		["wardrobe", Vector3(10.4, 0, 16), PI], ["wardrobe", Vector3(23.6, 0, 16), 0.0],
		["wardrobe", Vector3(3.4, 0, 4.5), PI], ["wardrobe", Vector3(30.6, 0, 4.5), 0.0],
	],
	"cover_count": 11,
	"covers": [
		[Vector3(13.5, 0, 11), Vector3(1.4, 2.2, 1.4)], [Vector3(20.5, 0, 11), Vector3(1.4, 2.2, 1.4)],
		[Vector3(13.5, 0, 17.5), Vector3(1.4, 2.2, 1.4)], [Vector3(20.5, 0, 17.5), Vector3(1.4, 2.2, 1.4)],
		[Vector3(17, 0, 14.5), Vector3(2.0, 2.2, 1.4)], [Vector3(17, 0, 10.5), Vector3(2.0, 1.2, 0.6)],
		[Vector3(17, 0, 18.5), Vector3(2.0, 1.2, 0.6)], [Vector3(12.5, 0, 14), Vector3(0.6, 1.2, 2.0)],
		[Vector3(21.5, 0, 14), Vector3(0.6, 1.2, 2.0)], [Vector3(5.5, 0, 12.5), Vector3(1.6, 1.2, 0.6)],
		[Vector3(28.5, 0, 12.5), Vector3(1.6, 1.2, 0.6)], [Vector3(5.5, 0, 22), Vector3(1.4, 2.2, 1.0)],
		[Vector3(28.5, 0, 22.5), Vector3(1.4, 2.2, 1.0)], [Vector3(10, 0, 4.5), Vector3(0.6, 1.2, 1.0)],
		[Vector3(24, 0, 4.5), Vector3(0.6, 1.2, 1.0)],
	],
	"props": [
		["crate", Vector3(10.7, 0, 8.7), 0.0, Vector3(1.3, 0.55, 1.3)],
		["crate_potatoes", Vector3(23.3, 0, 8.7), 0.0, Vector3(1.3, 0.65, 1.3)],
		["crate_tomatoes", Vector3(23.3, 0, 20.3), 0.0, Vector3(1.3, 0.6, 1.3)],
		["crate", Vector3(10.7, 0, 20.3), 0.3, Vector3(1.3, 0.55, 1.3)],
		["kitchentable_A_large_decorated", Vector3(5.5, 0, 9.9), 0.0, Vector3(1.9, 0.75, 1.3)],
		["cabinet_medium_decorated", Vector3(29.3, 0, 8.4), 0.0, Vector3(1.3, 1.2, 0.65)],
		["couch_pillows", Vector3(5.5, 0, 26.4), PI, Vector3(2.0, 0.8, 1.0)],
		["rug_rectangle_A", Vector3(28.5, 0.01, 20.5), 0.0, Vector3.ZERO],
		["cactus_medium_A", Vector3(25.5, 0, 26.5), 0.0, Vector3(0.5, 0.5, 0.5)],
		["pictureframe_large_A", Vector3(17, 1.8, 3.05), 0.0, Vector3.ZERO],
	],
	"key_points": [Vector3(4, 0, 11), Vector3(7.5, 0, 15), Vector3(29.5, 0, 11), Vector3(26, 0, 15), Vector3(4, 0, 18.8), Vector3(29, 0, 25), Vector3(15, 0, 9), Vector3(19, 0, 16), Vector3(16, 0, 4), Vector3(7.5, 0, 25)],
	"zone_points": [Vector3(7.5, 0, 9), Vector3(4, 0, 16), Vector3(26, 0, 9.5), Vector3(30, 0, 16.5), Vector3(7.5, 0, 19), Vector3(3.5, 0, 26.4), Vector3(26.5, 0, 24.5), Vector3(29, 0, 18.7), Vector3(19, 0, 4), Vector3(19, 0, 9)],
	"item_points": [Vector3(4, 0, 12.5), Vector3(7.5, 0, 13.5), Vector3(29, 0, 14), Vector3(26, 0, 13), Vector3(4, 0, 22), Vector3(29, 0, 20.5), Vector3(15.5, 0, 12.5), Vector3(18.5, 0, 12.5), Vector3(8, 0, 4.5), Vector3(26, 0, 4.5), Vector3(12, 0, 23.5)],
	"search_points": [Vector3(5.5, 0, 11), Vector3(28.5, 0, 11), Vector3(5.5, 0, 20), Vector3(28.5, 0, 20), Vector3(15.5, 0, 13), Vector3(18.5, 0, 16), Vector3(17, 0, 4.5), Vector3(17, 0, 23.5)],
}

const ALL: Array = [HOUSE, WAREHOUSE]
