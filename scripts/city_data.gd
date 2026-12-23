class_name CityData
## Hand-authored, compressed map of Hanoi from West Lake to Bạch Mai. x = east, y = south, in metres.
## Roads only need to cross or nearly touch: RoadGraph finds the junctions.

const ALLEY := 0
const STREET := 1
const AVENUE := 2

const BASE_ROADS := [
	# --- Outer ring and main arteries
	["Trần Quang Khải", AVENUE, [262,-290, 250,-200, 236,-60, 240,60, 252,180, 256,322]],
	["Phan Đình Phùng", AVENUE, [-365,-240, -325,-240, -128,-250, -20,-262]],
	["Hàng Đậu", AVENUE, [-20,-262, 120,-285, 262,-290]],
	["Giảng Võ", AVENUE, [-325,-60, -322,130, -325,318]],
	["Đại Cồ Việt", AVENUE, [-325,318, -125,322, 256,322]],
	["Lê Duẩn", AVENUE, [-130,-40, -135,125, -128,235, -125,322]],
	["Điện Biên Phủ", AVENUE, [-365,-96, -282,-98, -217,-97, -130,-40]],
	["Nguyễn Thái Học", AVENUE, [-325,-60, -220,-50, -130,-40]],
	["Tràng Thi", AVENUE, [-130,-40, -40,90, 20,125]],
	["Tràng Tiền", AVENUE, [20,125, 130,125, 246,120]],
	["Phố Huế", AVENUE, [75,125, 78,322]],
	["Trần Hưng Đạo", AVENUE, [-127,262, 70,270, 255,275]],
	# --- across the river: two bridges, the village roads and the tracks between the paddies
	["Cầu Chương Dương", STREET, [262,-290, 277,-290]],
	["Cầu Vĩnh Tuy", STREET, [256,322, 271,322]],
	["Cầu Chương Dương", STREET, [505,-290, 521,-290]],
	["Cầu Vĩnh Tuy", STREET, [505,322, 521,322]],
	["Ngọc Thụy", STREET, [521,-290, 531,-180, 523,-60, 531,60, 523,190, 521,322]],
	["Bồ Đề", STREET, [525,-20, 620,-30, 700,-10, 785,-16]],
	["Đường Cánh Đồng", ALLEY, [521,-290, 570,-304, 620,-300, 690,-286, 745,-240, 778,-150, 785,-16, 782,70, 766,170, 716,250, 650,300, 590,328, 521,322]],
	["Đường Ra Đồng", ALLEY, [650,-158, 690,-150, 730,-162, 778,-150]],
	["Đường Đê Quai", ALLEY, [660,60, 700,70, 740,58, 782,70]],
	["Ngõ Đình", ALLEY, [530,-170, 552,-178, 574,-160, 598,-168, 622,-150, 650,-158]],
	["Ngõ Giếng", ALLEY, [574,-160, 582,-132, 570,-108, 592,-88, 586,-66, 600,-28]],
	["Ngõ Ao Làng", ALLEY, [622,-150, 614,-122, 634,-104, 628,-78, 592,-88]],
	["Ngõ Cau", ALLEY, [598,-168, 590,-196, 606,-220, 590,-246, 612,-268, 620,-300]],
	["Ngõ Tre", ALLEY, [650,-158, 668,-180, 656,-206, 632,-214, 606,-220]],
	["Xóm Lò Gốm", ALLEY, [530,84, 556,92, 572,74, 600,84, 618,66, 646,78, 660,60]],
	["Ngõ Bát Tràng", ALLEY, [572,74, 566,46, 584,24, 576,-25]],
	["Ngõ Gốm Sứ", ALLEY, [600,84, 608,112, 592,134, 612,158, 600,184, 574,192, 524,178]],
	["Ngõ Ao Sen", ALLEY, [618,66, 630,36, 616,10, 626,-29]],
	["Ngõ Vườn Chuối", ALLEY, [612,158, 640,150, 656,124, 646,78]],
	["Xóm Bãi", ALLEY, [600,184, 612,214, 594,240, 604,268, 582,292, 590,328]],
	["Xóm Trại", ALLEY, [704,-11, 712,22, 698,46, 700,70]],
	["Xóm Đầm", ALLEY, [690,-150, 682,-112, 698,-76, 690,-44, 702,-11]],
	# --- Phúc Tân, outside the dyke: each lane from the dyke road goes through a gate in the wall
	["Cửa Khẩu Phúc Tân", ALLEY, [246.5,-168, 271,-166, 298,-158, 318,-148]],
	["Ngõ Vọng Hà", ALLEY, [239,-90, 262,-88, 292,-94, 320,-90]],
	["Cửa Khẩu Lê Lai", ALLEY, [239,32, 262,34, 291,28, 325,36]],
	["Ngõ Chương Dương", ALLEY, [249,150, 273,147, 301,154, 322,146]],
	["Ngõ Bảo Linh", ALLEY, [254,245, 278,243, 303,240]],
	["Phúc Tân", ALLEY, [273,-194, 271,-166, 267,-125, 260,-60, 262,34, 270,115, 276,180, 278,243, 279,280]],
	["Ngõ Bè Nổi", ALLEY, [299,-182, 298,-158, 295,-125, 289,-60, 291,28, 299,115, 303,180, 303,240, 298,268]],
	["Bờ Sông", ALLEY, [318,-148, 320,-90, 324,-24, 325,36, 326,88, 322,146, 316,201, 303,240]],
	["Ngách Phúc Tân", ALLEY, [260,-35, 290,-30, 324,-24]],
	["Ngách Bè Nổi", ALLEY, [266,80, 296,84, 326,88]],
	["Ngách Bảo Linh", ALLEY, [277,202, 303,205, 316,201]],
	# --- French Quarter
	["Hai Bà Trưng", STREET, [-133,155, 20,172, 135,175, 251,178]],
	["Lý Thường Kiệt", STREET, [-130,205, 70,222, 253,226]],
	["Bà Triệu", STREET, [20,125, 22,322]],
	["Quang Trung", STREET, [-45,85, -42,322]],
	["Ngô Quyền", STREET, [135,125, 138,322]],
	["Phan Chu Trinh", STREET, [195,122, 198,322]],
	["Ngõ Tràng Tiền", ALLEY, [102,125, 106,150, 104,174]],
	["Ngõ Bà Triệu", ALLEY, [21,246, 45,251, 76,247]],
	["Ngõ Tức Mạc", ALLEY, [-12,169, -14,214]],
	["Ngõ Hội Vũ", ALLEY, [-82,161, -80,209]],
	["Ngõ Phan Huy Chú", ALLEY, [165,176, 168,224, 166,273]],
	["Ngõ Vạn Kiếp", ALLEY, [225,178, 222,274]],
	["Ngõ Yết Kiêu", ALLEY, [-84,209, -85,264]],
	["Ngõ Vân Hồ", ALLEY, [108,271, 110,322]],
	["Ngõ Tô Hoàng", ALLEY, [-10,267, -12,322]],
	# --- Around Hoan Kiem lake
	["Lê Thái Tổ", STREET, [20,125, 5,60, 8,-20, 30,-62]],
	["Đinh Tiên Hoàng", STREET, [30,-62, 100,-62, 115,0, 112,70, 100,125]],
	["Hàng Khay", ALLEY, [150,-61, 158,-10]],
	["Lý Thái Tổ", STREET, [168,-60, 162,30, 160,124]],
	["Lê Lai", STREET, [114,30, 238,32]],
	["Nhà Chung", STREET, [-45,85, -36,10, -30,-65]],
	["Nhà Thờ", STREET, [6,12, -36,10]],
	["Phủ Doãn", STREET, [-78,-54, -80,30]],
	["Ngõ Huyện", ALLEY, [-33,-22, -79,-16]],
	["Ngõ Thọ Xương", ALLEY, [-32,-44, -56,-42, -57,-19]],
	["Ngõ Tràng Kênh", ALLEY, [200,-59, 203,31]],
	["Ngõ Tông Đản", ALLEY, [200,31, 203,122]],
	# --- Old Quarter
	["Hàng Bông", STREET, [30,-62, -40,-66, -130,-40]],
	["Cầu Gỗ", STREET, [100,-62, 170,-60, 236,-58]],
	["Hàng Đào", STREET, [50,-62, 48,-124]],
	["Hàng Ngang", STREET, [48,-124, 45,-166]],
	["Đồng Xuân", STREET, [45,-166, 42,-206, 38,-271]],
	["Hàng Bồ", STREET, [-62,-118, 48,-124]],
	["Hàng Bạc", STREET, [48,-124, 130,-128]],
	["Hàng Mắm", STREET, [130,-128, 242,-125]],
	["Lãn Ông", STREET, [-62,-162, 45,-166]],
	["Hàng Buồm", STREET, [45,-166, 150,-172]],
	["Mã Mây", STREET, [150,-172, 247,-168]],
	["Hàng Mã", STREET, [-61,-205, 42,-206]],
	["Hàng Chiếu", STREET, [42,-206, 150,-212, 251,-205]],
	["Lương Văn Can", STREET, [0,-64, -2,-121]],
	["Chả Cá", STREET, [-2,-121, -5,-263]],
	["Tạ Hiện", ALLEY, [101,-127, 102,-170]],
	["Đào Duy Từ", ALLEY, [102,-170, 104,-209]],
	["Đinh Liệt", STREET, [100,-62, 101,-127]],
	["Hàng Tre", STREET, [170,-60, 178,-130, 185,-210, 190,-287]],
	["Phùng Hưng", STREET, [-60,-256, -62,-150, -64,-60]],
	["Ngõ Phất Lộc", ALLEY, [130,-128, 140,-100, 134,-61]],
	["Ngõ Gạch", ALLEY, [73,-125, 72,-167]],
	["Ngõ Hàng Hành", ALLEY, [-24,-65, -26,-92, -1,-96]],
	["Ngõ Tạm Thương", ALLEY, [-44,-65, -42,-119]],
	["Ngõ Trung Yên", ALLEY, [75,-62, 74,-125]],
	["Ngõ Đồng Xuân", ALLEY, [72,-207, 76,-278]],
	["Ngõ Cao Thắng", ALLEY, [140,-211, 146,-285]],
	["Ngõ Cống Đục", ALLEY, [-33,-163, -34,-205, -32,-260]],
	# --- Railway street and Ba Dinh
	["Phố Đường Tàu", ALLEY, [-106,560, -106,322, -106,155, -105,-4]],
	["Ngõ Đường Tàu", ALLEY, [-105,-47, -98,-150, -95,-253, -92,-303, -88,-363, -84,-429, -82,-491]],
	["Lý Nam Đế", STREET, [-130,-250, -134,-150, -130,-40]],
	["Nguyễn Tri Phương", STREET, [-172,-248, -174,-69]],
	["Hoàng Diệu", STREET, [-216,-246, -217,-97]],
	["Hùng Vương", AVENUE, [-365,-240, -365,-62]],
	["Độc Lập", STREET, [-282,-242, -282,-98]],
	["Bắc Sơn", STREET, [-282,-169, -216,-169]],
	["Lê Hồng Phong", STREET, [-217,-97, -222,-50]],
	["Ngõ Trạm", ALLEY, [-63,-92, -101,-98]],
	["Ngõ Yên Ninh", ALLEY, [-61,-182, -97,-184]],
	# --- Dong Da: the maze
	["Văn Miếu", STREET, [-222,-50, -226,50]],
	["Quốc Tử Giám", STREET, [-323,56, -226,50, -133,46]],
	["Khâm Thiên", STREET, [-131,182, -230,190, -323,186]],
	["Ngõ Văn Chương", ALLEY, [-192,48, -188,92, -206,130, -196,187]],
	["Ngõ Linh Quang", ALLEY, [-270,53, -264,98, -282,140, -268,188]],
	["Ngõ Thông Phong", ALLEY, [-206,130, -264,98]],
	["Ngõ Lương Sử", ALLEY, [-188,92, -134,95]],
	["Ngõ Hồ Giám", ALLEY, [-282,140, -322,136]],
	["Ngách Văn Chương", ALLEY, [-206,130, -165,138, -134,134]],
	["Ngõ Cát Linh", ALLEY, [-175,-45, -178,5, -224,2]],
	["Ngõ Thổ Quan", ALLEY, [-172,186, -182,215, -165,240, -172,275, -160,321]],
	["Ngõ Chợ Khâm Thiên", ALLEY, [-225,190, -215,225, -235,255, -222,290, -228,320]],
	["Ngách Thổ Quan", ALLEY, [-182,215, -215,225]],
	["Ngách Cầu Mới", ALLEY, [-172,275, -222,290]],
	["Ngõ Trung Tả", ALLEY, [-280,188, -272,230, -290,265, -278,319]],
	["Ngách Trung Tả", ALLEY, [-235,255, -290,265]],
	["Ngõ Lệnh Cư", ALLEY, [-165,240, -128,240]],
	["Ngõ Toàn Thắng", ALLEY, [-290,265, -324,262]],
	# --- Tây Hồ: West Lake, Trúc Bạch and the dyke
	["Yên Phụ", AVENUE, [262,-290, 240,-360, 150,-430, 0,-475, -130,-500, -250,-500]],
	["Nghi Tàm", AVENUE, [-250,-500, -340,-545, -430,-562]],
	["Lạc Long Quân", AVENUE, [-622,-250, -650,-380, -625,-500, -540,-558, -430,-562]],
	["Thanh Niên", AVENUE, [-325,-240, -322,-300, -312,-380, -285,-455, -250,-500]],
	["Thụy Khuê", STREET, [-365,-240, -460,-238, -622,-250]],
	["Quán Thánh", STREET, [-322,-290, -130,-300, -20,-312, 110,-330, 249,-335]],
	["Hàng Than", STREET, [20,-271, 38,-320, 45,-461]],
	["Hàng Bún", STREET, [-60,-257, -55,-306, -50,-485]],
	["Châu Long", STREET, [-128,-250, -125,-300, -118,-400, -112,-497]],
	["Nguyễn Trường Tộ", STREET, [-121,-360, -52,-366, 41,-372, 205,-387]],
	["Phó Đức Chính", STREET, [-115,-428, -51,-430, 44,-432, 112,-441]],
	["Ngõ Hòe Nhai", ALLEY, [125,-332, 122,-380, 126,-435]],
	["Ngõ Hàng Than", ALLEY, [-5,-314, -3,-369, -2,-431]],
	["Ngõ Phó Đức Chính", ALLEY, [-2,-431, -4,-473]],
	["Ngõ Yên Phụ", ALLEY, [82,-326, 80,-375, 84,-437]],
	["Ngõ Hồng Phúc", ALLEY, [185,-332, 182,-385]],
	# --- The west: Kim Mã, Liễu Giai, Láng
	["Đường Bưởi", AVENUE, [-622,-250, -626,-60]],
	["Đường Láng", AVENUE, [-626,-60, -622,130, -600,318, -612,440, -590,560]],
	["Kim Mã", AVENUE, [-325,-60, -450,-66, -626,-60]],
	["Đội Cấn", STREET, [-535,-177, -624,-175]],
	["Liễu Giai", AVENUE, [-535,-244, -535,-66]],
	["Nguyễn Chí Thanh", AVENUE, [-472,-66, -466,62, -500,190, -600,318]],
	["Đê La Thành", STREET, [-322,130, -400,110, -466,62, -540,62, -624,60]],
	["Huỳnh Thúc Kháng", STREET, [-323,186, -400,190, -500,190]],
	["Chùa Láng", STREET, [-500,190, -560,150, -622,130]],
	["Thái Hà", AVENUE, [-325,318, -450,312, -600,318]],
	["Ngọc Hà", STREET, [-365,-96, -440,-98, -535,-118]],
	["Giang Văn Minh", STREET, [-400,-64, -398,30, -400,110]],
	["Ngọc Khánh", STREET, [-325,-2, -398,0, -469,-2]],
	["Đào Tấn", STREET, [-625,-120, -535,-118]],
	["Ngõ Vĩnh Phúc", ALLEY, [-585,-247, -586,-176, -588,-119, -584,-62]],
	["Ngõ Núi Trúc", ALLEY, [-361,-1, -363,60, -399,65]],
	["Ngách Núi Trúc", ALLEY, [-363,60, -323,57]],
	["Ngõ Ngọc Khánh", ALLEY, [-433,-1, -434,45, -440,81]],
	["Ngõ Giảng Võ", ALLEY, [-360,120, -363,152, -358,188]],
	["Ngõ Thành Công", ALLEY, [-430,88, -433,145, -430,190]],
	["Ngách Thành Công", ALLEY, [-363,152, -433,145]],
	["Ngõ Láng Hạ", ALLEY, [-360,188, -365,250, -362,316]],
	["Ngõ Thái Hà", ALLEY, [-420,190, -425,250, -418,313]],
	["Ngách Láng Hạ", ALLEY, [-425,250, -365,250, -323,253]],
	["Ngõ Nguyên Hồng", ALLEY, [-470,190, -472,250, -480,313]],
	["Ngách Nguyên Hồng", ALLEY, [-425,250, -472,250, -546,249]],
	["Ngõ Pháo Đài Láng", ALLEY, [-540,62, -545,108, -548,158]],
	["Ngõ Chùa Láng", ALLEY, [-585,61, -588,105, -588,141]],
	["Ngách Chùa Láng", ALLEY, [-545,108, -588,105]],
	["Ngõ Chùa Nền", ALLEY, [-500,62, -506,112, -483,126]],
	["Ngõ Trung Kính", ALLEY, [-560,150, -566,210, -552,257]],
	# --- The south: Bạch Mai, Bách Khoa, Tây Sơn
	["Trường Chinh", AVENUE, [-590,560, -330,556, -125,560, 110,562, 256,556]],
	["Trần Khánh Dư", AVENUE, [256,322, 253,440, 256,556]],
	["Giải Phóng", AVENUE, [-125,322, -128,440, -125,560]],
	["Tây Sơn", AVENUE, [-325,318, -332,440, -330,556]],
	["Bạch Mai", STREET, [78,322, 72,440, 75,561]],
	["Tạ Quang Bửu", STREET, [22,322, 26,400, 24,470, 26,561]],
	["Lê Thanh Nghị", STREET, [-127,470, 24,470, 74,470]],
	["Minh Khai", STREET, [74,470, 160,466, 254,470]],
	["Kim Ngưu", STREET, [165,322, 168,466, 170,560]],
	["Thanh Nhàn", STREET, [74,395, 166,398, 254,395]],
	["Phạm Ngọc Thạch", STREET, [-225,320, -230,440, -226,558]],
	["Tôn Thất Tùng", STREET, [-128,440, -230,440, -332,436]],
	["Thái Thịnh", STREET, [-332,436, -465,440, -612,440]],
	["Yên Lãng", STREET, [-460,313, -465,440, -460,558]],
	["Ngõ Xã Đàn", ALLEY, [-175,321, -180,380, -174,440]],
	["Ngõ Kim Liên", ALLEY, [-228,380, -180,380, -127,384]],
	["Ngõ Đông Tác", ALLEY, [-174,440, -180,500, -174,559]],
	["Ngõ Lương Định Của", ALLEY, [-228,500, -180,500, -127,498]],
	["Ngõ Nam Đồng", ALLEY, [-278,319, -282,380, -276,438]],
	["Ngách Nam Đồng", ALLEY, [-228,380, -282,380, -329,378]],
	["Ngõ Thịnh Quang", ALLEY, [-390,314, -395,380, -392,438]],
	["Ngách Thịnh Quang", ALLEY, [-329,382, -395,380, -463,378]],
	["Ngõ Thái Thịnh", ALLEY, [-392,438, -396,500, -390,557]],
	["Ngách Thái Thịnh", ALLEY, [-331,498, -396,500, -463,502]],
	["Ngõ Láng", ALLEY, [-490,314, -494,378, -490,440]],
	["Ngách Láng", ALLEY, [-463,378, -494,378]],
	["Ngõ Yên Lãng", ALLEY, [-500,440, -498,500, -505,558]],
	["Ngõ Quỳnh", ALLEY, [73,430, 120,432, 167,430]],
	["Ngõ Mai Hương", ALLEY, [138,322, 124,358, 122,396, 120,432, 118,467]],
	["Ngõ Trại Găng", ALLEY, [76,360, 124,358, 166,362, 206,360]],
	["Ngõ Lò Đúc", ALLEY, [198,322, 206,360, 208,396]],
	["Ngõ Hồng Mai", ALLEY, [118,467, 122,515, 120,561]],
	["Ngách Hồng Mai", ALLEY, [74,515, 122,515, 169,513]],
	["Ngõ Vĩnh Tuy", ALLEY, [210,468, 214,515, 212,557]],
	["Ngách Vĩnh Tuy", ALLEY, [169,513, 214,515, 255,512]],
	["Ngõ Bách Khoa", ALLEY, [25,400, 73,402]],
	["Ngõ Vân Đồn", ALLEY, [48,322, 50,401]],
	["Ngõ Trại Cá", ALLEY, [25,515, 74,513]],
]

## Points of interest that get a lot reserved next to a road.
const BASE_WAREHOUSES := [
	{"id": "longbien", "name": "Kho Long Biên", "at": [222, -306], "goods": ["food", "bulky", "flower", "parcel"], "blurb": "Market goods: food, rice, flowers"},
	{"id": "ga", "name": "Kho Ga Hà Nội", "at": [-160, 70], "goods": ["parcel", "parcel", "document", "bulky"], "blurb": "Railway freight: steady parcels"},
	{"id": "chohom", "name": "Kho Chợ Hôm", "at": [100, 300], "goods": ["parcel", "fabric", "fabric", "food"], "blurb": "Fabric market: light, long haul"},
	{"id": "badinh", "name": "Kho Ba Đình", "at": [-250, -262], "goods": ["document", "document", "flower", "gift"], "blurb": "Ministries: urgent papers, gifts"},
	{"id": "giangvo", "name": "Kho Giảng Võ", "at": [-345, 100], "goods": ["electronics", "ceramic", "parcel", "gift"], "blurb": "Expo halls: fragile, top pay"},
	{"id": "quangan", "name": "Chợ Hoa Quảng An", "at": [-300, -505], "goods": ["flower", "flower", "gift", "parcel"], "blurb": "Night flower market: light, urgent"},
	{"id": "caugiay", "name": "Kho Cầu Giấy", "at": [-560, -90], "goods": ["parcel", "electronics", "document", "parcel"], "blurb": "Online shops: phones and parcels"},
	{"id": "langha", "name": "Kho Thái Hà", "at": [-440, 332], "goods": ["electronics", "parcel", "fabric", "gift"], "blurb": "Computer street: boxes, good pay"},
	{"id": "bachmai", "name": "Kho Bạch Mai", "at": [95, 455], "goods": ["food", "parcel", "bulky", "food"], "blurb": "South market: groceries, heavy sacks"},
	{"id": "battrang", "name": "Kho Bát Tràng", "at": [548, 40], "goods": ["ceramic", "ceramic", "food", "flower"], "blurb": "Pottery and garden produce, over the river"},
]
const BASE_GARAGES := [
	{"id": "g1", "name": "Sửa Xe Phùng Hưng", "at": [-45, -190]},
	{"id": "g2", "name": "Sửa Xe Khâm Thiên", "at": [-250, 205]},
	{"id": "g3", "name": "Sửa Xe Hai Bà Trưng", "at": [215, 192]},
	{"id": "g4", "name": "Sửa Xe Thụy Khuê", "at": [-420, -222]},
	{"id": "g5", "name": "Sửa Xe Tây Sơn", "at": [-350, 460]},
	{"id": "g6", "name": "Sửa Xe Kim Ngưu", "at": [185, 345]},
]
const BASE_FUELS := [
	{"id": "f1", "name": "Xăng Hàng Đậu", "at": [90, -298]},
	{"id": "f2", "name": "Xăng Lê Duẩn", "at": [-152, 110]},
	{"id": "f3", "name": "Xăng Trần Hưng Đạo", "at": [50, 288]},
	{"id": "f4", "name": "Xăng Giảng Võ", "at": [-343, -30]},
	{"id": "f5", "name": "Xăng Yên Phụ", "at": [20, -452]},
	{"id": "f6", "name": "Xăng Đào Tấn", "at": [-520, -100]},
	{"id": "f7", "name": "Xăng Giải Phóng", "at": [-150, 520]},
	{"id": "f8", "name": "Xăng Đường Láng", "at": [-590, 210]},
	{"id": "f9", "name": "Xăng Minh Khai", "at": [225, 485]},
	{"id": "f10", "name": "Xăng Ngọc Thụy", "at": [545, -100]},
]

## Sights and hand-placed buildings: [kind, x, y, degrees clockwise, scale]. What each
## kind looks like, and how much ground it needs, is in Landmarks.KINDS.
const BASE_BUILDINGS := [
	["turtle_tower", 58, 58, 0, 1], ["ngoc_son", 72, -14, 0, 1],
	["cathedral", -59, 9, 0, 1], ["flag_tower", -195, -140, 0, 1], ["opera", 218, 150, 0, 1], ["temple_of_literature", -262, 0, 0, 1],
	# Ba Đình
	["ba_dinh_square", -320.5, -169, 0, 1], ["mausoleum", -400, -169, -90, 1], ["presidential_palace", -399, -212, -90, 1],
	["ho_chi_minh_museum", -402, -126, -90, 1], ["one_pillar", -440, -132, 0, 1.2], ["stilt_house", -437, -190, 0, 1],
	["bach_thao", -488, -174.5, 0, 1], ["national_assembly", -249, -135, 90, 1], ["party_office", -249, -212, 90, 1],
	["war_memorial", -249, -184, 0, 1], ["doan_mon", -195, -195, 90, 1], ["foreign_ministry", -195, -116, 0, 1],
	# the rest of the city
	["quan_thanh", -290, -315, 0, 1], ["cua_bac", -175, -274, 0, 1], ["water_tower", -2, -288, 0, 1], ["dong_xuan", 59, -238, 0, 1],
	["history_museum", 218, 82, 0, 1], ["station", -150, 271, 0, 1], ["glass_tower", -440, -31, 0, 1], ["twin_towers", -540, 378, 0, 1],
	["hanoi_museum", -545, 500, 0, 1], ["dong_da_mound", -290, 500, 0, 1], ["bach_khoa", -40, 515, 0, 1], ["two_sisters", 210, 432, 0, 1],
	["thong_nhat", -35, 395, 0, 1], ["tran_quoc", -372, -345, 0, 1], ["tay_ho_temple", -468, -478, 0, 1], ["thu_le", -545, 0, 0, 1],
	# courts beside the big parks
	["tennis", -511, -257, -85.8, 1], ["tennis", -481, -254, -85.8, 1], ["tennis", -548, 45, -88.6, 1], ["tennis", -287, 452, -87.8, 1],
	["tennis", -95, 365, 0, 1], ["tennis", -182, -313, 87, 1],
	["pickleball", -446, -222, 178.8, 1], ["pickleball", -518, 45, 180, 1], ["pickleball", -95, 395, 0, 1], ["pickleball", 129, 45, 0, 1],
	["pickleball", -227, -310, -3, 1], ["pickleball", -245, 497, 178.1, 1], ["pickleball", -545, 455, -90, 1],
]

## Water you can ride around: [centre x, centre y, radius x, radius y, willows]
const BASE_LAKES := [
	[60, 30, 34, 70, true],       # Hoan Kiem
	[-478, -395, 140, 125, true], # West Lake
	[-215, -388, 72, 52, true],   # Truc Bach
	[-545, 0, 44, 32, false],     # Thu Le
	[-35, 395, 40, 32, false],    # Bay Mau
]
## Low ground that floods in heavy rain: [x, z, radius].
const BASE_BASINS := [
	[-35, 225, 58],    # Quang Trung, Lý Thường Kiệt
	[-8, -138, 55],    # Hàng Bồ, Chả Cá
	[60, -330, 60],    # Quán Thánh, Hàng Than
	[-222, 5, 50],     # Văn Miếu
	[-235, 195, 70],   # Khâm Thiên
	[-578, -160, 58],  # Đội Cấn
	[-535, 165, 70],   # Chùa Láng
	[-425, 320, 82],   # Thái Hà
	[-330, 535, 78],   # Trường Chinh, Tây Sơn
	[150, 470, 80],    # Minh Khai
	[322, 40, 70],     # Phúc Tân, where the river itself comes up
	[318, -112, 56],
]
## City side of the Red River.
const RIVER := [276,-285, 262,-372, 163,-456, 5,-502, -130,-528, -255,-528, -335,-571, -430,-590, -560,-612, -760,-650]
## Everything the maps show, and the outline houses stay inside.
const WORLD := Rect2(-672, -588, 1476, 1172)
## The road bridges over the Red River: [name, x, y of the foot by the city, x, y of the other one].
const BRIDGES := [["Cầu Chương Dương", 277.0, -290.0, 505.0, -290.0], ["Cầu Vĩnh Tuy", 271.0, 322.0, 505.0, 322.0]]
const FIELD_TRACKS := ["Đường Cánh Đồng", "Đường Ra Đồng", "Đường Đê Quai"]
## The land across the river, for the maps.
const FAR := [499,-600, 501,-150, 497,0, 501,150, 496,400, 499,600, 1000,600, 1000,-600]
## Phúc Tân's shore, north to south as x, z. The land behind it reaches back to the dyke wall.
const BANK := [263,-216, 291,-210, 314,-192, 336,-150, 341,-90, 345,-24, 348,36, 347,90, 343,146, 336,201, 324,250, 302,288, 268,304]
## Flyovers as ["avenue it follows|its name", x, y of the junction it crosses].
const FLYOVERS := [
	["Trường Chinh|Cầu vượt Ngã Tư Sở", -330, 556],
	["Giảng Võ, Tây Sơn|Cầu vượt Thái Hà", -325, 318],
	["Lê Duẩn, Giải Phóng|Cầu vượt Kim Liên", -125, 322],
]
const DYKE := [250,-200, 236,-60, 240,60, 252,180, 256,322]
const LIMITS := [-645,-255, -672,-385, -645,-512, -548,-582, -430,-584, -334,-563, -252,-517, -130,-517, 4,-492,
	157,-446, 253,-366, 273,-285, 246,-60, 250,60, 262,180, 266,322, 266,575, -596,578, -630,440, -616,318, -640,130, -643,-60]

const SHOP_SIGNS := [
	"PHỞ BÒ", "BÚN CHẢ", "CÀ PHÊ", "BIA HƠI", "TẠP HÓA", "SỬA XE", "CẮT TÓC", "BÁNH MÌ",
	"NHÀ THUỐC", "KHÁCH SẠN", "TRÀ ĐÁ", "CHẢ CÁ", "BÁNH CUỐN", "XÔI CHÈ", "QUẦN ÁO", "GIÀY DÉP",
	"VÀNG BẠC", "ĐIỆN THOẠI", "CƠM RANG", "LẨU NƯỚNG", "PHỞ GÀ", "HOA TƯƠI", "SÁCH CŨ", "KARAOKE",
	"TRÀ SỮA", "BÚN BÒ HUẾ", "ỐC NÓNG", "PHOTOCOPY", "VĂN PHÒNG", "ĐỒ GỖ", "MAY ĐO", "KEM TRÀNG TIỀN",
	"BÁNH TÔM HỒ TÂY", "CHÁO SƯỜN", "NƯỚC MÍA", "BÚN ĐẬU", "NEM RÁN", "CÀ PHÊ TRỨNG", "NET CỎ", "GIẶT LÀ",
	"NHA KHOA", "XE ĐẠP", "RƯỢU BIA", "LAPTOP CŨ", "THUỐC NAM", "GỐM SỨ", "TRANH TƯỜNG", "CHÈ BƯỞI",
]

## The centre line of the dyke road at a given z.
static func dyke(z: float) -> float:
	for i in range(0, DYKE.size() - 2, 2):
		if z <= DYKE[i + 3] or i == DYKE.size() - 4:
			return lerpf(DYKE[i], DYKE[i + 2], (z - DYKE[i + 1]) / (DYKE[i + 3] - DYKE[i + 1]))
	return DYKE[0]

static func district_of(p: Vector2) -> int:
	if p.x > 430.0:
		return 8
	if p.x > 246.0 and p.y > -216.0 and p.y < 304.0 and p.x > dyke(p.y) + 12.0:
		return 7
	if p.x > -528.0 and p.x < -120.0 and p.y > -234.0 and p.y < -84.0:
		return 3
	if p.y < -268.0 or (p.x < -325.0 and p.y < -205.0):
		return 4
	if p.x < -325.0:
		return 5
	if p.y > 322.0 and p.x > -120.0:
		return 6
	if p.x < -120.0:
		return 2 if p.y > -45.0 else 3
	if p.y < -50.0:
		return 0
	return 1

const DISTRICTS := ["Old Quarter", "French Quarter", "Đống Đa", "Ba Đình", "Tây Hồ", "Cầu Giấy", "Hai Bà Trưng", "Phúc Tân", "Long Biên"]
const DISTRICT_COLORS := [Color("f2a83b"), Color("6fc3df"), Color("e0665c"), Color("8fce5a"), Color("4fc9a8"), Color("b48be8"), Color("e58fc0"), Color("c9a27a"), Color("b6cf4a")]


# ---------------------------------------------------------------- the map in use
## The built-in map above, unless the map editor has saved another one.
const FILE := "res://data/map.json"
const SPARE := "user://map.json"       ## where an exported game has to keep it
const DEPOTS := {"warehouse": "warehouses", "garage": "garages", "fuel": "fuels"}
static var ROADS: Array = []           ## [name, type, [x, y, x, y, ...]]
static var WAREHOUSES: Array = []
static var GARAGES: Array = []
static var FUELS: Array = []
static var LAKES: Array = []
static var BASINS: Array = []
static var BUILDINGS: Array = []       ## {kind, at, turn, scale} and, for houses, {w, d, floors}
static var custom := false
static var file := FILE                 ## tests point this elsewhere

static func _static_init() -> void:
	open_saved()

## Back to what is on disk.
static func open_saved() -> void:
	apply(base())
	custom = false
	for f in [file] if OS.has_feature("editor") else [SPARE, file]:
		if FileAccess.file_exists(f):
			var m := read(f)
			if not m.is_empty():
				apply(m)
				custom = true
				return

static func use_base() -> void:
	apply(base())
	custom = false

static func base() -> Dictionary:
	var things := []
	for b in BASE_BUILDINGS:
		things.append({"kind": b[0], "at": [b[1], b[2]], "turn": b[3], "scale": b[4]})
	return {"version": 1, "roads": BASE_ROADS.duplicate(true), "lakes": BASE_LAKES.duplicate(true), "basins": BASE_BASINS.duplicate(true), "buildings": things,
		"warehouses": BASE_WAREHOUSES.duplicate(true), "garages": BASE_GARAGES.duplicate(true), "fuels": BASE_FUELS.duplicate(true)}

static func current() -> Dictionary:
	return {"version": 1, "roads": ROADS.duplicate(true), "lakes": LAKES.duplicate(true), "basins": BASINS.duplicate(true), "buildings": BUILDINGS.duplicate(true),
		"warehouses": WAREHOUSES.duplicate(true), "garages": GARAGES.duplicate(true), "fuels": FUELS.duplicate(true)}

static func apply(m: Dictionary) -> void:
	ROADS = m.roads
	for r in ROADS:
		r[1] = int(r[1]) # JSON only knows floats
	LAKES = m.lakes
	BASINS = m.basins
	BUILDINGS = m.buildings
	WAREHOUSES = m.warehouses
	GARAGES = m.garages
	FUELS = m.fuels

## Reads a saved map; {} when the file is broken, so the game falls back to the built-in one.
static func read(path: String) -> Dictionary:
	var m = JSON.parse_string(FileAccess.get_file_as_string(path))
	if m is Dictionary:
		var whole := true
		for k in ["roads", "lakes", "basins", "buildings", "warehouses", "garages", "fuels"]:
			whole = whole and m.get(k) is Array
		if whole and m.roads.size() > 0 and m.warehouses.any(func(w): return w.id == "ga"):
			return m
	push_warning("%s is not a usable map" % path)
	return {}

## Writes the map, one item per line so that changes are easy to follow. Keeps the last version as .bak.
static func write(m: Dictionary, path := file) -> bool:
	if path == FILE and not OS.has_feature("editor"):
		path = SPARE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	var parts := PackedStringArray(["\"version\": 1"])
	for k in ["roads", "lakes", "basins", "buildings", "warehouses", "garages", "fuels"]:
		var rows: Array = m[k].map(func(x): return "  " + JSON.stringify(x))
		parts.append("\"%s\": [\n%s\n ]" % [k, ",\n".join(PackedStringArray(rows))])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("{\n " + ",\n ".join(parts) + "\n}\n")
	f.close()
	return true

## What does not fit, as [list, index, text, where]. The game leaves these out rather than break.
static func problems(g: RoadGraph) -> Array:
	var out := []
	var tar := CollisionGrid.new() # the carriageways and the railway
	for e in g.edges:
		tar.add((e.pa + e.pb) * 0.5, e.dir, Vector2(e.length * 0.5, e.half - 0.6), e.id)
	for i in Train.LINE.size() - 1:
		var d := Train.LINE[i + 1] - Train.LINE[i]
		tar.add((Train.LINE[i] + Train.LINE[i + 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5, 2.2), -1)
	for x in g.islands:
		out.append(["roads", x[0], "%s is not joined to the rest" % ROADS[x[0]][0], x[1]])
	for i in BUILDINGS.size():
		var b: Dictionary = BUILDINGS[i]
		if not Landmarks.KINDS.has(b.kind):
			out.append(["buildings", i, "Unknown building '%s'" % b.kind, Vector2(b.at[0], b.at[1])])
			continue
		if Landmarks.KINDS[b.kind].get("water", false):
			continue
		var q := Landmarks.plot(b, true)
		var hit := tar.first_hit(q[0], q[1], q[2])
		if hit >= 0:
			var on: String = "the railway" if tar.height[hit] < 0.0 else g.edges[int(tar.height[hit])].name
			out.append(["buildings", i, "%s stands on %s" % [Landmarks.KINDS[b.kind].name, on], q[0]])
	for i in LAKES.size():
		var l: Array = LAKES[i]
		var c := Vector2(l[0], l[1])
		var r := Vector2(l[2], l[3])
		for e in g.edges:
			var swell := r + Vector2.ONE * (e.half + 0.4)
			var p := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, (e.pa - c) / swell, (e.pb - c) / swell)
			if p.length() < 1.0:
				out.append(["lakes", i, "%s runs into the water" % e.name, c + p * swell])
				break
	return out
