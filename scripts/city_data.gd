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
	["Điện Biên Phủ", STREET, [-365,-96, -282,-98, -217,-97, -174,-69, -150,-70, -131,-78]],
	["Nguyễn Thái Học", AVENUE, [-325,-60, -220,-50, -130,-40]],
	["Tràng Thi", STREET, [-130,-40, -90,-15, -80,31, -40,90, 20,125]],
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
	# upstream, under Long Biên and Chương Dương bridges
	["Gầm Cầu Long Biên", ALLEY, [299,-182, 302,-212, 304,-252, 302,-290, 294,-322, 276,-340]],
	["Bãi Sông Hồng", ALLEY, [318,-148, 324,-190, 331,-226, 331,-254, 329,-290, 316,-314, 294,-322]],
	["Ngách Chân Cầu", ALLEY, [273,-194, 280,-212, 302,-212]],
	["Cửa Khẩu Long Biên", ALLEY, [256.67,-250, 280,-247, 304,-252, 331,-254]],
	# downstream, under Vĩnh Tuy bridge to the end of the dyke
	["Bạch Đằng", ALLEY, [279,280, 297,300]],
	["Gầm Cầu Vĩnh Tuy", ALLEY, [298,268, 297,300, 297,322, 299,360, 296,400, 298,440, 294,476, 292,500, 288,524, 274,542]],
	["Bãi Vĩnh Tuy", ALLEY, [316,201, 324,250, 324,290, 324,322, 322,360, 327,400, 322,440, 319,470, 312,498, 288,524]],
	["Cửa Khẩu Thanh Lương", ALLEY, [255.02,361, 276,360, 299,360, 322,360]],
	["Cửa Khẩu Bạch Đằng", ALLEY, [253.25,430, 275,432, 298,440, 322,440]],
	["Cửa Khẩu Vĩnh Tuy", ALLEY, [254.55,500, 274,502, 292,500, 312,498]],
	["Ngõ Đê Hữu Hồng", ALLEY, [276,360, 274,396, 275,432, 277,468, 274,502, 274,542]],
	["Ngách Thanh Lương", ALLEY, [274,396, 296,400, 327,400]],
	# --- French Quarter
	["Hai Bà Trưng", STREET, [-133,155, 20,172, 135,175, 251,178]],
	["Lý Thường Kiệt", STREET, [-130,205, 70,222, 253,226]],
	["Bà Triệu", STREET, [20,125, 22,322]],
	["Quang Trung", STREET, [-40,90, -42,322]],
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
	["Nhà Chung", STREET, [-40,90, -28,68, -36,10, -30,-65]],
	["Nhà Thờ", STREET, [6,12, -36,10]],
	["Phủ Doãn", STREET, [-78,-54, -76,-8, -87,2]],
	["Ngõ Huyện", ALLEY, [-33,-22, -76,-16]],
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
	["Phố Đường Tàu", ALLEY, [-150,559.5, -150,384, -154,321.4, -167,290, -167,248, -158,205, -158,60, -152,30, -131.2,0, -110,-27.5]],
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
	["Ngách Văn Chương", ALLEY, [-206,130, -174,138, -134,134]],
	["Ngõ Cát Linh", ALLEY, [-175,-45, -178,5, -224,2]],
	["Ngõ Thổ Quan", ALLEY, [-172,186, -182,215, -176,240, -181,275, -181,321]],
	["Ngõ Chợ Khâm Thiên", ALLEY, [-225,190, -215,225, -235,255, -222,290, -228,320]],
	["Ngách Thổ Quan", ALLEY, [-182,215, -215,225]],
	["Ngách Cầu Mới", ALLEY, [-181,275, -222,290]],
	["Ngõ Trung Tả", ALLEY, [-280,188, -272,230, -290,265, -278,319]],
	["Ngách Trung Tả", ALLEY, [-235,255, -290,265]],
	["Ngõ Lệnh Cư", ALLEY, [-176,240, -128,240]],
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
	["Nguyễn Trường Tộ", STREET, [-121,-360, -52,-366, 41,-372, 188,-370, 205,-387]],
	["Phó Đức Chính", STREET, [-115,-428, -51,-430, 44,-432, 92,-420, 100,-445]],
	["Ngõ Hòe Nhai", ALLEY, [125,-332, 122,-380, 126,-435]],
	["Ngõ Hàng Than", ALLEY, [-5,-314, -3,-369, -2,-431]],
	["Ngõ Phó Đức Chính", ALLEY, [-2,-431, -4,-473]],
	["Ngõ Yên Phụ", ALLEY, [82,-326, 80,-375, 84,-422]],
	["Ngõ Hồng Phúc", ALLEY, [185,-332, 182,-370]],
	# --- The west: Kim Mã, Liễu Giai, Láng
	["Đường Bưởi", AVENUE, [-622,-250, -626,-60]],
	["Đường Láng", AVENUE, [-626,-60, -622,130, -600,318, -612,440, -590,560]],
	["Kim Mã", AVENUE, [-325,-60, -450,-66, -626,-60]],
	["Đội Cấn", STREET, [-535,-177, -624,-175]],
	["Liễu Giai", AVENUE, [-535,-244, -535,-66]],
	["Nguyễn Chí Thanh", AVENUE, [-472,-66, -466,62, -500,190, -537,262, -545,314]],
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
	["Ngách Nguyên Hồng", ALLEY, [-425,250, -472,250, -530,249]],
	["Ngõ Pháo Đài Láng", ALLEY, [-540,62, -545,108, -548,158]],
	["Ngõ Chùa Láng", ALLEY, [-585,61, -588,105, -588,141]],
	["Ngách Chùa Láng", ALLEY, [-545,108, -588,105]],
	["Ngõ Chùa Nền", ALLEY, [-500,62, -506,112, -483,126]],
	["Ngõ Trung Kính", ALLEY, [-560,150, -566,210, -536,260]],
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
	# --- crooked lanes inside the blocks: 16 come out somewhere else, 46 are dead ends.
	# An end that must stay a dead end has to be 14 m from other roads, or it is joined to them.
	# Those called Hẻm are narrower, see RoadGraph.HEM.
	["Hẻm 26 Nam Đồng", ALLEY, [-281,393, -262,394, -254,409, -260,421, -260.7,438.8]],
	["Ngách 70 Linh Quang", ALLEY, [-275,124, -291,121, -288,110, -302,109, -303,119, -306.7,133.8]],
	["Ngõ 75 Hàng Chiếu", ALLEY, [61,-207, 55,-187, 67,-181, 75,-187, 102.8,-185.6]],
	["Hẻm 41 Quang Trung", ALLEY, [-43,254, -26,252, -28,232, -7,231, 2,243, -14,251]],
	["Ngõ 23 Châu Long", ALLEY, [-127,-319, -142,-327, -150,-320, -145,-312, -144.3,-299.3]],
	["Ngõ 61 Lý Thái Tổ", ALLEY, [161,91, 177,87, 185,105]],
	["Ngách 12 Thịnh Quang", ALLEY, [-393,351, -410,354, -417,346, -427,352, -426,364, -426.4,379.1]],
	["Ngõ 49 Bà Triệu", ALLEY, [20,193, 40,188, 44,199, 64,199, 64.7,173.2]],
	["Hẻm 35 Chả Cá", ALLEY, [-3,-143, 18,-147, 23,-134, 33,-136, 47.1,-137]],
	["Ngách 63 Trung Kính", ALLEY, [-559,234, -541,223, -548,212, -531,202, -515.9,179.4]],
	["Ngách 85 Thái Thịnh", ALLEY, [-393,527, -409,525, -412,513, -423,513, -423,526, -443,532, -446,545, -460.5,545.6]],
	["Ngõ 5 Hàng Mã", ALLEY, [9,-206, 10,-189, 18,-183, 30,-184, 43.6,-185]],
	["Hẻm 46 Thông Phong", ALLEY, [-228,118, -214,102, -217,88]],
	["Ngõ 63 Khâm Thiên", ALLEY, [-209,188, -215,168, -230,162]],
	["Ngách 32 Thành Công", ALLEY, [-376,151, -373,169, -382,175, -401,168]],
	["Ngõ 22 Mã Mây", ALLEY, [163,-171, 158,-188, 172,-195, 173.1,-210.4]],
	["Hẻm 36 Thịnh Quang", ALLEY, [-391,332, -372,331, -364,341, -365,359, -347,362, -346.5,378.6]],
	["Ngõ 3 Hàng Chiếu", ALLEY, [118,-210, 121,-192, 136,-195, 139,-183, 139.7,-171.4]],
	["Ngõ 40 Đinh Tiên Hoàng", ALLEY, [109,86, 128,91, 140,108, 160.3,108.4]],
	["Hẻm 72 Khâm Thiên", ALLEY, [-224,302, -242,298, -244,279, -254,271, -256.2,258.9]],
	["Hẻm 65 Đông Tác", ALLEY, [-175,451, -164,451, -162,465, -169,470, -168.5,482, -161.5,480, -161,499.3]],
	["Hẻm 78 Thái Thịnh", ALLEY, [-476,440, -482,460, -476,473, -481,487]],
	["Hẻm 36 Chùa Láng", ALLEY, [-572,146, -575,163, -591,162, -597,169]],
	["Ngõ 31 Yên Lãng", ALLEY, [-463,398, -447,393, -434,403]],
	["Hẻm 63 Thành Công", ALLEY, [-432,159, -450,159, -463,146, -472,150]],
	["Ngõ 11 Phùng Hưng", ALLEY, [-62,-135, -43,-138, -42,-150, -28,-147]],
	["Ngõ 68 Giang Văn Minh", ALLEY, [-399,81, -380,77, -376,86, -367,88]],
	["Ngách 13 Khâm Thiên", ALLEY, [-227,243, -211,254, -193,245]],
	["Hẻm 93 Láng Hạ", ALLEY, [-399,250, -393,269, -380,268, -381,280]],
	["Hẻm 42 Quán Thánh", ALLEY, [-244,-294, -244,-278, -226,-279, -218,-272]],
	["Ngõ 43 Thụy Khuê", ALLEY, [-570,-246, -569,-226, -558,-219, -563,-201, -558,-193]],
	["Ngõ 47 Tạ Quang Bửu", ALLEY, [24,454, 6,448, -3,457, -16,448, -24,457, -35,446]],
	["Ngõ 41 Nhà Chung", ALLEY, [-35,-4, -18,-2, -8,-15]],
	["Hẻm 76 Nguyên Hồng", ALLEY, [-478,295, -497,294, -501,280]],
	["Hẻm 26 Thịnh Quang", ALLEY, [-393,427, -413,425, -420,413]],
	["Ngõ 88 Hàng Chiếu", ALLEY, [89,-209, 92,-229, 109,-224, 115,-231]],
	["Ngõ 75 Hàng Bún", ALLEY, [-54,-349, -38,-343, -34,-353, -24,-351]],
	["Ngõ 44 Thụy Khuê", ALLEY, [-387,-240, -389,-259, -376,-261, -367,-253, -355,-266, -363,-274, -353,-288]],
	["Hẻm 52 Cát Linh", ALLEY, [-205,3, -205,-18, -193,-25]],
	["Ngách 40 Nguyên Hồng", ALLEY, [-491,250, -492,231, -505,232]],
	["Ngõ 82 Đào Tấn", ALLEY, [-558,-119, -554,-136, -564,-140, -561,-152, -551,-158]],
	["Hẻm 43 Trung Tả", ALLEY, [-283,251, -299,247, -296,230, -312,226, -305,209, -297,206]],
	["Ngách 38 Nguyên Hồng", ALLEY, [-451,250, -447,268, -454,276, -448,289]],
	["Hẻm 62 Thái Thịnh", ALLEY, [-575,440, -578,457, -591,467]],
	["Ngõ 58 Quán Thánh", ALLEY, [50,-322, 50,-303, 63,-296]],
	["Ngõ 70 Nhà Chung", ALLEY, [-38,29, -20,30, -14,48]],
	["Hẻm 48 Giang Văn Minh", ALLEY, [-398,11, -378,15, -377,26, -387,37, -379,46]],
	["Ngõ 52 Phạm Ngọc Thạch", ALLEY, [-227,541, -246,540, -251,522, -244,513]],
	["Hẻm 55 Thành Công", ALLEY, [-431,107, -416,112, -419,122, -407,136, -396,127, -380,134]],
	["Ngách 28 Cao Thắng", ALLEY, [142,-242, 125,-245, 117,-262, 127,-268]],
	["Hẻm 13 Ngô Quyền", ALLEY, [138,306, 155,304, 165,289, 177,291, 179,300]],
	["Ngõ 38 Thụy Khuê", ALLEY, [-596,-248, -594,-265, -608,-266, -606,-281, -588,-282, -587,-293, -601,-303]],
	["Hẻm 99 Phạm Ngọc Thạch", ALLEY, [-229,413, -209,418, -199,411]],
	["Ngách 67 Láng Hạ", ALLEY, [-363,229, -383,229, -383,216, -396,211, -407,215, -407,224]],
	["Ngõ 37 Hàng Buồm", ALLEY, [114,-170, 118,-150, 136,-151]],
	["Ngách 86 Thái Thịnh", ALLEY, [-394,515, -374,511, -368,527, -350,530, -351,539]],
	["Hẻm 6 Đê La Thành", ALLEY, [-572,61, -567,45, -576,40, -591,43, -597,35]],
	["Ngõ 42 Hai Bà Trưng", ALLEY, [147,175, 153,156, 167,160, 173,145, 160,141]],
	["Hẻm 51 Quang Trung", ALLEY, [-44,151, -60,147, -65,137, -74,135]],
	["Hẻm 45 Đê La Thành", ALLEY, [-333,127, -339,144, -350,144, -349,165, -340,167]],
	["Ngõ 35 Khâm Thiên", ALLEY, [-170,185.1, -172,166, -180,171, -185,165]],
	["Hẻm 30 Hàng Bún", ALLEY, [-54,-329, -73,-331, -73,-347]],
]

## Points of interest that get a lot reserved next to a road.
const BASE_WAREHOUSES := [
	{"id": "longbien", "name": "Kho Long Biên", "at": [222, -306], "goods": ["food", "bulky", "flower", "parcel"], "blurb": "Market goods: food, rice, flowers"},
	{"id": "ga", "name": "Kho Ga Hà Nội", "at": [-106, 70], "goods": ["parcel", "parcel", "document", "bulky"], "blurb": "Railway freight: steady parcels"},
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
	{"id": "f2", "name": "Xăng Lê Duẩn", "at": [-108, 112]},
	{"id": "f3", "name": "Xăng Trần Hưng Đạo", "at": [50, 288]},
	{"id": "f4", "name": "Xăng Giảng Võ", "at": [-343, -30]},
	{"id": "f5", "name": "Xăng Yên Phụ", "at": [20, -452]},
	{"id": "f6", "name": "Xăng Đào Tấn", "at": [-520, -100]},
	{"id": "f7", "name": "Xăng Giải Phóng", "at": [-103, 520]},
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
	# khu tập thể
	["tap_the_long", -215.4, 471.5, 88.1, 1], ["tap_the", -311.5, 405, 93.3, 1], ["tap_the_long", -507.6, 146.4, -75.1, 1], ["tap_the", -342.1, 30.3, -90.9, 1],
	["tap_the", -80, 456.5, 0, 1], ["tap_the", 37.4, 359.3, 87.1, 1], ["tap_the", -526, 426.5, 0, 1], ["tap_the", -450.2, 471.4, 87.6, 1], ["tap_the_long", -66, -398.2, -88.4, 1],
	# the rest of the city
	["quan_thanh", -290, -315, 0, 1], ["cua_bac", -175, -274, 0, 1], ["water_tower", -2, -288, 0, 1], ["dong_xuan", 59, -238, 0, 1],
	["history_museum", 218, 82, 0, 1], ["station", -150, 271, 0, 1], ["stadium", -433.5, -31, 180, 1], ["twin_towers", -540, 378, 0, 1],
	["hanoi_museum", -545, 500, 0, 1], ["dong_da_mound", -290, 500, 0, 1], ["bach_khoa", -40, 515, 0, 1], ["two_sisters", 210, 432, 0, 1],
	["thong_nhat", -35, 395, 0, 1], ["tran_quoc", -372, -345, 0, 1], ["tay_ho_temple", -478, -471, 0, 1], ["thu_le", -545, 0, 0, 1],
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
	[318, 420, 60],
]
## City side of the Red River.
const RIVER := [278,-368, 262,-372, 163,-456, 5,-502, -130,-528, -255,-528, -335,-571, -430,-590, -560,-612, -760,-650]
## Everything the maps show, and the outline houses stay inside.
const CITY := Rect2(-672, -1194, 1484, 1800) ## what the map editor works on
const WORLD := Rect2(-672, -2700, 1484, 3306) ## and the same with the mountains
## The road bridges: [name, x, y of one end, x, y of the other, how it is built]. An end lies on a road:
## at a road's own end the bridge goes straight on, anywhere else a short piece of street leads up to it.
const BASE_BRIDGES := [["Cầu Chương Dương", 277.0, -290.0, 505.0, -290.0, TRUSS], ["Cầu Vĩnh Tuy", 271.0, 322.0, 505.0, 322.0, PLAIN],
	["Cầu Tứ Liên", -48.3, -501.5, -48.3, -749.0, CABLES], ["Cầu Đông Trù", 740.0, -364.0, 740.0, -456.0, ARCH],
	["Cầu Thanh Trì", 274.0, 557.0, 543.0, 557.0, PLAIN], ["Cầu Nhật Tân", -586.0, -584.0, -460.0, -862.0, CABLES]]
enum {PLAIN, TRUSS, CABLES, ARCH}
const BASE_AIRPORT := {"at": [-262.0, -1042.8], "turn": 0.36}
const FIRST_AIRPORT := {"at": [582.6, -677.7], "turn": 28.3213}   ## where it was before version 16
## The land in the middle of the river, as x, y of points its shore bends through, and what is on it: see Sandbank.
const SANDBANK := [277,-514, 280,-470, 306,-442, 336,-418, 352,-376, 366,-335, 380,-300, 384,-280, 394,-267, 409,-264, 421,-272, 423,-286,
	416,-310, 410,-345, 398,-385, 384,-420, 366,-458, 340,-491, 318,-508, 295,-520]
const SANDBANK_BEDS := [[318, -478, 17, 13], [362, -398, 14, 15]]
const SANDBANK_BOATS := [[336.0, -406.0, 0.7], [429.0, -330.0, 0.2], [378.0, -262.0, 1.1]]
## The green bank under Cầu Tứ Liên, planted like the sandbank: west of the railway, between it and the road, and the land in front of the houses.
const WOODS := [
	[-182,-757, -160,-782, -105,-814, -91,-802, -89,-716, -120,-722, -152,-738],
	[-75,-712, -62,-710, -56,-718, -56,-775, -58,-828, -75,-828],
	[-691,-948, -588,-943, -524,-899, -475,-879, -475,-845, -509,-815, -603,-840, -691,-855],
	[-460,-843, -347,-825, -248,-806, -160,-776, -101,-761, -102,-742, -125,-722, -199,-746, -297,-778, -406,-798, -460,-806, -470,-820],
	[-62,-710, -42,-695, -15,-687, 22,-688, 60,-696, 100,-707, 126,-724, 148,-741, 60,-741, -10,-743, -40,-744, -56,-741],
]
## Silt the river has left along the city's side, overgrown in the same way: either side of Cầu Nhật Tân, and
## of Cầu Tứ Liên. Each reaches in under the bank; what lies behind the bank is cut off.
const SHOALS := [
	[-711,-675, -632,-677, -575,-666, -570,-646, -581,-609, -647,-607, -711,-623],
	[-561,-636, -534,-670, -485,-678, -453,-655, -357,-643, -258,-623, -160,-604, -101,-586, -93,-559, -93,-516, -179,-516, -283,-528, -376,-559, -475,-579, -555,-597],
	[-77,-567, -69,-581, -55,-581, -48,-569, -48,-508, -79,-508],
	[-37,-567, -22,-571, -2,-561, 77,-540, 165,-500, 222,-456, 229,-436, 220,-417, 136,-446, 37,-476, -34,-498],
]
const FIELD_TRACKS := ["Đường Vườn Dâu", "Đường Ra Đồng", "Đường Đê Quai"]
## The shores across the Red River, as x, z of points the water bends through; see shoreline().
## Down the south bank of the Đuống, round the confluence, then down the Red River past the villages.
const FAR := [1400,-270, 1250,-290, 1100,-368, 960,-414, 870,-402, 800,-383, 740,-373, 680,-378, 620,-394, 575,-396, 535,-382, 508,-358,
	498,-325, 497,-290, 494,-232, 482,-185, 463,-130, 455,-70, 458,-5, 474,65, 491,140, 498,210, 496,270, 498,322, 502,375, 507,455,
	522,520, 548,600, 580,700, 598,790, 585,880, 550,960, 530,1040, 550,1200, 560,1400]
## Down the north bank of the Đuống, round the airport, then up the Red River to the west.
const FAR_NORTH := [1400,-330, 1250,-352, 1100,-430, 960,-478, 870,-462, 800,-441, 740,-434, 680,-438, 635,-447, 594,-455, 558,-468, 524,-491, 500,-522,
	478,-566, 463,-609, 450,-648, 435,-682, 410,-710, 371,-729, 313,-740, 250,-745, 189,-745, 152,-741, 126,-724, 100,-707,
	60,-696, 22,-688, -15,-687, -42,-695, -64,-711, -90,-715, -122,-722, -152,-737, -186,-757, -330,-796, -560,-846, -800,-896, -1300,-960]
## The city's side, south of where anyone can ride.
const NEAR_SOUTH := [288,578, 294,620, 315,690, 338,770, 332,860, 305,940, 288,1020, 300,1200, 300,1400]
## Roads that came after the first version of the map; saved maps from before get them when
## they are read, in place of any of LAID_BEFORE (version 4 moved the airport and its bridge).
const NEW_ROADS := [
	["Cầu Tứ Liên", 1, [-50, -484.6, -48.3, -501.5]],
	["Võ Nguyên Giáp", 1, [-48.3, -749, -43, -762, -12, -768]], # as wide as the bridges at either end, and an avenue between them
	["Võ Nguyên Giáp", 2, [-12, -768, 165, -767, 212, -776, 239, -776, 290, -769, 352, -756, 414, -739, 451, -713, 484, -695, 660, -600, 710, -566, 732, -539, 738, -515, 740, -474]],
	["Võ Nguyên Giáp", 1, [740, -474, 740, -456]],
	["Đê Sông Đuống", 1, [740, -364, 740, -346, 690, -341, 620, -344, 521, -338, 521, -290]],
	["Quốc lộ 3", 1, [-12, -768, -8, -800, -2, -862]],
	["Đường Vĩnh Ngọc", 0, [117, -767, 122, -792, 134, -847, 139, -862]],
	["Đường Hải Bối", 0, [350, -757, 338, -777, 336, -800, 332, -862]],
	["Đường Đông Hội", 0, [484, -695, 500, -656, 505, -617, 506, -593, 523.5, -560, 551, -527, 586, -500, 632, -484, 698, -471, 740, -474]],
	["Ngõ Đông Ngàn", 0, [505, -616, 560, -587, 593.5, -578, 644, -565, 663.5, -539, 696, -500, 698, -471]],
	["Ngõ Xuân Trạch", 0, [593.5, -578, 593.5, -562, 586, -547, 603, -535, 603, -521, 644, -510, 635, -484]],
	["Ngách Giếng Làng", 0, [560, -587, 568, -614]],
	["Ngách Bờ Ao", 0, [663.5, -539, 680, -547]],
]
## And with version 5: the villages further down the river, and the bridge to them.
const SOUTH_ROADS := [
	["Cầu Thanh Trì", 1, [256, 556, 274, 557]],
	["Cầu Thanh Trì", 1, [543, 557, 560, 557]],
	["Đường Đông Dư", 1, [521, 322, 527, 380, 531, 450, 545, 510, 560, 557, 575, 610, 600, 690, 612, 735]],
	["Đường Đa Tốn", 1, [560, 557, 640, 565, 710, 555, 772, 560]],
	["Đường Đồng Nam", 0, [716, 250, 748, 330, 770, 420, 778, 510, 772, 560, 768, 600, 735, 680, 680, 725, 612, 735]],
	["Ngõ Cự Khối", 0, [527, 380, 552, 374, 578, 390, 604, 380, 632, 396, 660, 388, 700, 400, 734, 386, 762, 392]],
	["Ngõ Cây Đa", 0, [578, 390, 586, 420, 572, 446, 590, 470, 584, 500, 604, 528, 600, 561]],
	["Ngõ Thổ Khối", 0, [531, 450, 552, 454, 572, 446]],
	["Ngõ Vườn Ổi", 0, [660, 388, 652, 418, 668, 446, 650, 474, 664, 504, 648, 532, 652, 563.3]],
	["Ngõ Ao Làng", 0, [590, 470, 620, 462, 650, 474]],
	["Xóm Chuối", 0, [632, 396, 640, 360, 624, 335, 650, 300]],
	["Đường Vườn Dâu", 0, [668, 446, 704, 456, 738, 446, 773, 455]],
	["Ngách Vườn Nhãn", 0, [586, 420, 614, 427]],
	["Ngõ Kim Lan", 0, [575, 610, 602, 604, 628, 620, 654, 608, 684, 622, 718, 612, 760.6, 618]],
	["Ngõ Lò Bát", 0, [628, 620, 634, 648, 618, 670, 632, 694, 650, 729.4]],
	["Ngõ Văn Đức", 0, [587.5, 650, 604, 660, 618, 670]],
	["Ngõ Bến Đò", 0, [684, 622, 676, 650, 690, 676, 680, 725]],
	["Ngõ Rặng Tre", 0, [654, 608, 666, 586, 674, 560.1]],
]
const SOUTH_PLACES := {
	"garages": [{"id": "g7", "name": "Sửa Xe Đa Tốn", "at": [715, 573]}],
	"fuels": [{"id": "f11", "name": "Xăng Đông Dư", "at": [560, 497]}],
}
## With version 13: a village road to Cầu Đông Trù, and somewhere to fill up and mend a bike in Đông Hội, where the airport was.
const DYKE_LANE := ["Đường Bờ Đê", 0, [740,-346, 742,-326, 741.5,-313, 738.5,-305, 736,-292, 733,-279, 731,-267, 729,-253.4]]
const AIRPORT_PLACES := {
	"garages": [{"id": "g_airport", "name": "Sửa Xe Đông Hội", "at": [585, -622]}],
	"fuels": [{"id": "f_airport", "name": "Xăng Đông Hội", "at": [548, -643]}],
}
## And with version 12: the old lanes between West Lake and the dyke, and the isle of the Tây Hồ temple.
const LAKE_ROADS := [
	["Xuân Diệu", 1, [-450, -561.3, -444, -546, -400, -525, -351, -498, -316, -474, -285, -455]],
	["Ngõ 28 Xuân Diệu", 0, [-388, -518.4, -378.5, -535]],
	["Ngõ 52 Xuân Diệu", 0, [-367, -506.8, -355.5, -527.5]],
	["Ngõ 76 Xuân Diệu", 0, [-343, -492.5, -331.5, -509.5]],
	["Đặng Thai Mai", 1, [-478, -560.3, -480, -535, -478, -512, -478, -493]],
	["Ngõ 36 Đặng Thai Mai", 0, [-478, -493, -496, -489, -501, -470, -496, -452, -478, -446]],
	["Ngõ 42 Đặng Thai Mai", 0, [-478, -493, -460, -489, -455, -470, -460, -452, -478, -446]],
]
## And with version 15: the country north of the airport road, as far as the map goes.
const LONGER := {
	"Quốc lộ 3": [[-12, -768, -8, -800, -2, -862], [4, -930, 2, -1010, -6, -1090, -4, -1182]],
	"Đường Vĩnh Ngọc": [[117, -767, 122, -792, 134, -847, 139, -862], [146, -930, 140, -1006, 144, -1096, 148, -1182]],
	"Đường Hải Bối": [[350, -757, 338, -777, 336, -800, 332, -862], [326, -930, 334, -1010, 331, -1090, 336, -1182]],
}
const NORTH_ROADS := [
	["Đường Vân Trì", 1, [-650, -1050, -560, -1040]],
	["Đường Vân Trì", 2, [-560, -1040, -470, -1024, -400, -1012, -82, -1010, 2, -1010, 140, -1006, 334, -1010]], # past the airport
	["Đường Vân Trì", 1, [334, -1010, 480, -1000, 620, -985, 700, -973, 785, -962]],
	["Đường Tiên Dương", 0, [700, -973, 722, -900, 748, -800, 764, -700, 758, -600, 738, -515]],
	["Ngõ Vân Trì", 0, [4, -930, 40, -924, 72, -938, 108, -928, 146, -930]],
	["Ngõ Đình Vân", 0, [72, -938, 80, -972, 72, -1008]],
	["Ngõ Chợ Vân", 0, [146, -930, 190, -940, 230, -926, 280, -938, 326, -930]],
	["Ngõ Giếng Vân", 0, [230, -926, 238, -966, 230, -1008]],
	["Ngõ Nam Hồng", 0, [-6, -1090, 60, -1084, 144, -1096, 240, -1086, 331, -1090]],
	["Ngõ Tằng My", 0, [240, -1086, 246, -1050, 230, -1008]],
	["Ngõ Kim Chung", 0, [-191, -1010.7, -206, -960, -240, -932, -296, -936, -324, -980, -330, -1011.6]],
	["Ngõ Bầu", 0, [-404, -1012.7, -412, -1092, -462, -1112, -516, -1092, -524, -1033.6]],
	["Ngõ Cổ Dương", 0, [480, -1000, 486, -1062, 540, -1092, 602, -1060, 620, -985]],
]
## With version 16: the way from the new Cầu Nhật Tân to the airport, the road along the bank, and lanes between them.
const LINK_ROADS := [
	["Võ Chí Công", 2, [-625, -500, -628, -536, -614, -570, -586, -584]],
	["Đường Âu Cơ", 2, [-586, -584, -540, -558]],
	["Đường Nhật Tân - Nội Bài", 2, [-460, -862, -448, -888, -374, -988, -366, -1011.8]],
	["Đường Hoàng Sa", 2, [-460, -862, -424, -859, -335, -843, -178, -805, -130, -786, -82, -773, -43, -762]],
	["Ngõ Đại Mạch", 0, [-524, -1033.6, -525, -995, -498, -978, -465, -978, -429, -1017]],
	["Ngõ Nhuế", 0, [-206, -960, -132, -963, -118, -985, -106, -1010.2]],
	["Đường Cổ Điển", 0, [-237, -932.4, -237, -890, -220, -876, -191, -863, -170, -848, -178, -805]],
	["Đường Uy Nỗ", 0, [433, -1003.2, 431, -912, 495, -912, 528, -938, 567, -938, 587, -927, 593, -894, 609, -887, 678, -887, 689, -857, 737, -842]],
	["Ngõ Kính Nỗ", 0, [528, -938, 554, -966, 572, -990]],
	["Ngõ Phúc Lộc", 0, [587, -927, 607, -949, 633, -944, 675, -940, 678, -976.3]],
	["Ngõ Tàm Xá", 0, [329.2, -894, 358, -891, 387, -864, 431, -912]],
	["Ngõ Xuân Canh", 0, [387, -864, 382, -844, 404, -812, 421, -753, 419, -735.5]],
	["Ngõ Lực Canh", 0, [764, -700, 724, -700, 742, -674, 740, -657, 711, -628, 688, -581]],
	["Đường Cổ Loa", 1, [600, -632.4, 606, -662, 606, -690]],
]
## Roads that became wide with it, as [name, what it ran through before, [type, course] of each part now].
const GROWN_ROADS := [
	["Quốc lộ 3", [-12, -768, -8, -800, -2, -862, 4, -930, 2, -1010, -6, -1090, -4, -1182],
		[[2, [-12, -768, -8, -800, -2, -862, 4, -930, 2, -1010]], [1, [2, -1010, -6, -1090, -4, -1182]]]],
	["Đường Hải Bối", [350, -757, 338, -777, 336, -800, 332, -862, 326, -930, 334, -1010, 331, -1090, 336, -1182],
		[[2, [350, -757, 347, -784, 339, -812, 332, -862, 326, -930, 334, -1010]], [0, [334, -1010, 331, -1090, 336, -1182]]]],
	["Đường Vân Trì", [-650, -1050, -470, -1040, -330, -1030, -200, -1015, -82, -1010, 2, -1010, 140, -1006, 334, -1010, 480, -1000, 620, -985, 700, -973, 785, -962], []],
	["Ngõ Kim Chung", [-200, -1015, -206, -960, -240, -932, -296, -936, -324, -980, -330, -1030], []],
	["Ngõ Bầu", [-330, -1030, -338, -1090, -400, -1112, -460, -1090, -470, -1040], []],
]
const LINK_PLACES := {
	"garages": [{"id": "g_port", "name": "Sửa Xe Nội Bài", "at": [-236, -993]}],
	"fuels": [{"id": "f_port", "name": "Xăng Nội Bài", "at": [-215, -993]}],
}
## Cổ Loa where the airport was, and what goes with an airport across the road from the new one.
const CO_LOA := {"kind": "co_loa", "at": [606, -752], "turn": 0.0, "scale": 1}
const PORT_TOWN := [
	{"kind": "lake_hotel", "label": "NỘI BÀI", "at": [-305, -988], "turn": 180.4, "scale": 1},
	{"kind": "airport_parking", "at": [-268, -984], "turn": 180.4, "scale": 1},
	{"kind": "air_cargo", "at": [-157, -984], "turn": 180.4, "scale": 1},
]

static func _over_nhat_tan(m: Dictionary) -> void:
	for l in [m.roads, m.bridges]:
		for r in l: # the first bridge of that name, unless somebody drew another
			if r[0] == "Cầu Nhật Tân" and (_same(r.slice(1, 5), BASE_BRIDGES[2].slice(1, 5)) if l == m.bridges else _same(r[2], NEW_ROADS[0][2])):
				r[0] = "Cầu Tứ Liên"
	for w in GROWN_ROADS:
		for i in m.roads.size():
			if m.roads[i][0] == w[0] and _same(m.roads[i][2], w[1]):
				m.roads.remove_at(i)
				var now: Array = w[2].map(func(p): return [w[0], p[0], p[1]]) if not w[2].is_empty() else NORTH_ROADS.filter(func(r): return r[0] == w[0])
				m.roads.append_array(now.duplicate(true))
				break
	for r in LINK_ROADS:
		if not m.roads.any(func(q): return q[0] == r[0]):
			m.roads.append(r.duplicate(true))
	if not m.bridges.any(func(r): return r[0] == "Cầu Nhật Tân"):
		m.bridges.append(BASE_BRIDGES[-1].duplicate())
	for k in AIRPORT_PLACES:
		for p in m[k]:
			if p.id == AIRPORT_PLACES[k][0].id and p.name.ends_with(" Sân Bay"):
				p.name = AIRPORT_PLACES[k][0].name
		for p in LINK_PLACES[k]:
			if not m[k].any(func(q): return q.id == p.id):
				m[k].append(p.duplicate(true))
	if _same(m.airport.at, FIRST_AIRPORT.at): # one that somebody moved stays, and so does the land round it
		m.airport = BASE_AIRPORT.duplicate(true)
	if _same(m.airport.at, BASE_AIRPORT.at) and not m.buildings.any(func(b): return b.kind == "co_loa"):
		_plant(m, [CO_LOA.duplicate(true)] + PORT_TOWN.duplicate(true))

const NORTH_PLACES := {
	"garages": [{"id": "g_north", "name": "Sửa Xe Vân Trì", "at": [190, -1022]}],
	"fuels": [{"id": "f_north", "name": "Xăng Vân Trì", "at": [40, -1024]}],
}

static func _go_north(m: Dictionary) -> void:
	var had: Array = m.roads.map(func(q): return q[0])
	for r in m.roads:
		if LONGER.has(r[0]) and _same(r[2], LONGER[r[0]][0]): # not if somebody had changed its course
			r[2] = r[2] + LONGER[r[0]][1]
	for r in NORTH_ROADS:
		if not r[0] in had:
			m.roads.append(r.duplicate(true))
	for k in NORTH_PLACES:
		for p in NORTH_PLACES[k]:
			if not m[k].any(func(q): return q.id == p.id):
				m[k].append(p.duplicate(true))

# Version 17: the university's grounds, Thống Nhất park with its lake, Thiền Quang lake, the station
# between the track and Lê Duẩn, a garden round the water tower, a roundabout and a bigger ministry.
## Road -> [its course before, and now; empty when it is gone].
const REROUTED := {
	"Trần Hưng Đạo": [[-127,262, 70,270, 255,275], [21.5,268, 70,270, 255,275]],
	"Quang Trung": [[-40,90, -42,322], [-40,90, -41.1,213]],
	"Hẻm 41 Quang Trung": [[-43,254, -26,252, -28,232, -7,231, 2,243, -14,251], []],
	"Ngõ Tô Hoàng": [[-10,267, -12,322], []],
	"Ngõ Yết Kiêu": [[-84,209, -85,264], []],
	"Ngõ Tức Mạc": [[-12,169, -14,214], []],
	"Ngõ Hội Vũ": [[-82,161, -80,209], [-82,161, -84,209]],
	"Ngõ 47 Tạ Quang Bửu": [[24,454, 6,448, -3,457, -16,448, -24,457, -35,446], []],
	"Ngách Văn Chương": [[-206,130, -174,138, -134,134], [-206,130, -174,138, -158,136]],
	"Điện Biên Phủ": [[-365,-96, -282,-98, -217,-97, -174,-69, -150,-70, -131,-78], [-365,-96, -282,-98, -221.5,-57]],
	"Nguyễn Thái Học": [[-325,-60, -220,-50, -130,-40], [-325,-60, -250,-53, -221.5,-57, -192,-47, -130,-40]],
	"Lê Hồng Phong": [[-217,-97, -222,-50], [-217,-97, -221.5,-57]],
	"Văn Miếu": [[-222,-50, -226,50], [-221.5,-57, -226,50]],
}
const BLOCK_ROADS := [
	["Trần Phú", STREET, [-217,-97, -174,-69, -150,-70, -131,-78]],
	["Đại Học", STREET, [-61,322, -61,470]],
	["Thư Viện", STREET, [-127.3,400, 26,400]],
]
## What moves, as [kind, from, to, turn, scale]; no third item when it goes.
const MOVED := [
	["station", [-150, 271], [-151.1, 149], 0, 1], ["hospital", [-94, 295.2], [-152, 268], -90, 0.85],
	["dong_xuan", [59, -238], [59, -230.5], 0, 0.94], ["thong_nhat", [-35, 395], [-50, 266], 0, 1],
	["foreign_ministry", [-195, -116], [-240, -92.4], 34, 1], ["park", [-289, -81], [-314, -81], 180, 1],
	["park", [-53, 342]], ["park", [-100.4, 433]], ["tennis", [-95, 365]], ["pickleball", [-95, 395]], ["tap_the", [-80, 456.5]],
]
const BLOCK_THINGS := [
	# the university: a square and the tall building to the north-west, the library to the north-east
	{"kind": "square", "label": "Quảng trường Bách Khoa", "at": [-91.5, 346], "turn": 180, "scale": 1, "w": 44, "d": 25},
	{"kind": "campus_tower", "at": [-91.5, 376], "turn": 180, "scale": 1},
	{"kind": "flower_garden", "label": "Vườn hoa Bách Khoa", "at": [-18.5, 346], "turn": 180, "scale": 1, "w": 60, "d": 24},
	{"kind": "campus_library", "at": [-31, 376], "turn": 180, "scale": 1},
	{"kind": "pickleball", "at": [3, 378], "turn": 0, "scale": 1},
	# dormitories round a yard to the south-west, lecture halls and a park to the south-east
	{"kind": "tap_the_long", "at": [-91.3, 455.8], "turn": 0, "scale": 1},
	{"kind": "tap_the_great", "at": [-83.2, 417.5], "turn": 0, "scale": 1},
	{"kind": "tap_the_small", "at": [-106, 414.6], "turn": 0, "scale": 1},
	{"kind": "badminton", "at": [-106, 438], "turn": 0, "scale": 1},
	{"kind": "garden", "at": [-83, 438.5], "turn": 0, "scale": 1, "w": 30, "d": 15},
	{"kind": "park", "label": "Công viên Sinh Viên", "at": [-24, 423.6], "turn": 0, "scale": 1, "w": 58, "d": 31},
	{"kind": "campus_hall", "at": [-24, 452], "turn": 180, "scale": 1},
	{"kind": "tap_the_small", "at": [10.6, 449.5], "turn": -90, "scale": 0.95},
	# round the water tower
	{"kind": "flower_garden", "label": "Vườn hoa Hàng Đậu", "at": [-32.6, -287.2], "turn": -7, "scale": 1, "w": 34, "d": 25},
]
const THONG_NHAT_LAKE := [-50, 265, 44, 28, true, [1,0.06, 0.78,0.72, 0.3,1, -0.2,0.84, -0.66,0.98, -1,0.36, -0.88,-0.42, -0.5,-0.96, 0.02,-0.82, 0.56,-1, 0.92,-0.6]]
const THIEN_QUANG := [-10.3, 192.4, 20, 11.2, true, [1,-0.3, 0.98,0.72, 0.8,1, 0,0.92, -0.86,0.78, -1,0.4, -0.98,-0.72, -0.8,-1, 0,-0.86, 0.84,-0.68]]
const BLOCK_LANDS := [
	["grass", [-129,212, -41,213, 21,218, 21.5,268, 22,322, -125,322, -127,268]],
	["grass", [-41,165, 20,172, 21,218, -41,213]],
	["grass", [-125,322, 22,322, 26,400, 24,470, -127,470, -128,440]],
	["grass", [-60,-258, -32,-261, -5,-264, 20,-269, 38,-320, -5,-314, -20,-312, -55,-308]],
	["grass", [-282,-111.5, -217,-111.5, -217,-97, -221.5,-57, -282,-98]],
]

## Only where the map still is as it was: whatever somebody has changed stays as they made it.
static func _new_blocks(m: Dictionary) -> void:
	var done := {}
	for i in range(m.roads.size() - 1, -1, -1):
		var r: Array = m.roads[i]
		if REROUTED.has(r[0]) and _same(r[2], REROUTED[r[0]][0]):
			done[r[0]] = true
			if REROUTED[r[0]][1].is_empty():
				m.roads.remove_at(i)
			else:
				r[2] = REROUTED[r[0]][1].duplicate()
	var had: Array = m.roads.map(func(q): return q[0])
	for r in BLOCK_ROADS:
		if not r[0] in had and (r[0] != "Trần Phú" or done.has("Điện Biên Phủ")):
			m.roads.append(r.duplicate(true))
	var lake := false
	for l in m.lakes:
		if l.size() < 6 and _same(l.slice(0, 4), [-35, 395, 40, 32]):
			l.assign(THONG_NHAT_LAKE.duplicate(true))
			lake = true
	if lake:
		m.lakes.append(THIEN_QUANG.duplicate(true))
	for v in MOVED:
		for i in range(m.buildings.size() - 1, -1, -1):
			var b: Dictionary = m.buildings[i]
			if b.kind != v[0] or not _same(b.at, v[1]):
				continue
			if v.size() < 3:
				m.buildings.remove_at(i)
				continue
			b.at = v[2].duplicate()
			b.turn = v[3]
			b.scale = v[4]
			if b.kind == "park":
				b.w = 56
	_plant(m, BLOCK_THINGS.duplicate(true))
	m.lands = m.get("lands", [])
	m.lands.append_array(BLOCK_LANDS.duplicate(true))

# Version 18: Điện Biên Phủ runs down to Cửa Nam, the roundabout is where it meets Độc Lập, Nguyễn Thái Học
# is straight again, Trần Phú is the short street to Lý Nam Đế, and the ministry stands north of it all.
## Street -> its course, whichever of the ones before (version 17, or the first map) it still has.
const BA_DINH := {
	"Điện Biên Phủ": [-365,-96, -282.5,-94, -244,-87.5, -217,-82, -174,-73, -148,-68.4, -130,-40],
	"Nguyễn Thái Học": [-325,-60, -222,-50, -130,-40],
	"Lê Hồng Phong": [-217,-82, -222,-50],
	"Văn Miếu": [-222,-50, -226,50],
	"Hoàng Diệu": [-216,-246, -217,-82],
	"Nguyễn Tri Phương": [-172,-248, -174,-73],
	"Độc Lập": [-282,-242, -282.5,-94],
	"Lý Nam Đế": [-130,-250, -134,-150, -127,-80, -130,-40], # leaves room for both beside it
	"Trần Phú": [-148,-68.4, -127.2,-80],
}
const BA_DINH_BEFORE := {
	"Hoàng Diệu": [-216,-246, -217,-97],
	"Nguyễn Tri Phương": [-172,-248, -174,-69],
	"Độc Lập": [-282,-242, -282,-98],
	"Lý Nam Đế": [-130,-250, -134,-150, -130,-40],
	"Trần Phú": [-217,-97, -174,-69, -150,-70, -131,-78],
}
const BA_DINH_LAWN := ["grass", [-282,-111.5, -217,-111.5, -217,-82, -244,-87.5, -282.5,-94]]

static func _ba_dinh(m: Dictionary) -> void:
	var done := {}
	for r in m.roads:
		if not BA_DINH.has(r[0]):
			continue
		var before: Array = REROUTED[r[0]][1] if REROUTED.has(r[0]) else BA_DINH_BEFORE[r[0]]
		if _same(r[2], before):
			r[2] = BA_DINH[r[0]].duplicate()
			done[r[0]] = true
	if not done.has("Điện Biên Phủ"): # somebody laid it their own way
		return
	if done.has("Lê Hồng Phong") and done.has("Hoàng Diệu"): # as in the real city: west of the roundabout, and all the way down
		for r in m.roads:
			if done.has(r[0]):
				match r[0]:
					"Điện Biên Phủ": r[2] = r[2].slice(2)
					"Lê Hồng Phong": r[2] = [-365,-96, -282.5,-94]
					"Hoàng Diệu": r[2] = [-216,-246, -217,-82, -222,-50]
	if not m.roads.any(func(q): return q[0] == "Chu Văn An"):
		m.roads.append(["Chu Văn An", STREET, [-282.5,-94, -300,-57.6]])
	for b in m.buildings:
		if b.kind == "foreign_ministry" and _same(b.at, [-240, -92.4]):
			b.at = [-239.5, -104.1]
			b.turn = 0
			b.scale = 0.85
		elif b.kind == "park" and _same(b.at, [-314, -81]): # the new street takes its end
			b.at = [-325.5, -80]
			b.w = 32
	for l in m.lands:
		if l == BLOCK_LANDS[-1]:
			l.assign(BA_DINH_LAWN.duplicate(true))

# Version 19: the old Giảng Võ is Tôn Đức Thắng and a new Giảng Võ runs west of it, Cát Linh carries on from
# Quốc Tử Giám, Ngọc Khánh and Đê La Thành move south, and Khâm Thiên slants down to meet Đê La Thành.
## Street -> what it is now, as [name, type, course]; empty when it is gone.
const GIANG_VO := {
	"Giảng Võ": ["Tôn Đức Thắng", AVENUE, [-325,-60, -322,130, -325,318]],
	"Ngọc Khánh": ["Núi Trúc", STREET, [-325,-2, -398,0, -469,-2]],
	"Đê La Thành": ["Đê La Thành", STREET, [-612.5,211, -578,213.3, -522.6,234.1, -477.7,248.7, -433.5,262, -381,284.6, -345,292, -324.6,290]],
	"Khâm Thiên": ["Khâm Thiên", STREET, [-131,182, -172,185.3, -197,194, -216,208, -232.5,225.6, -253.7,242.6, -279.6,263.4, -303,284, -324.6,290]],
	"Giang Văn Minh": ["Giang Văn Minh", STREET, [-400,-64, -398,0]],
	# the lanes that open onto them
	"Ngõ Cát Linh": ["Ngõ Văn Miếu", ALLEY, [-175,-45, -178,5, -224,2]],
	"Hẻm 52 Cát Linh": ["Hẻm 52 Văn Miếu", ALLEY, [-205,3, -205,-18, -193,-25]],
	"Ngõ Núi Trúc": ["Ngõ Núi Trúc", ALLEY, [-361,-1, -363,57]],
	"Ngách Núi Trúc": [],
	"Ngõ Ngọc Khánh": ["Ngõ 45 Núi Trúc", ALLEY, [-440,-1.2, -440.5,45, -439,80.6]],
	"Hẻm 48 Giang Văn Minh": ["Hẻm 48 Giảng Võ", ALLEY, [-398,11, -378,15, -374,24, -382,31, -378.5,40]],
	"Ngõ 68 Giang Văn Minh": ["Ngõ 68 Giảng Võ", ALLEY, [-399,81, -380,77, -376,86, -367,88]],
	"Hẻm 55 Thành Công": ["Hẻm 55 Thành Công", ALLEY, [-431,107, -419,112, -417,124]],
	"Ngách 32 Thành Công": ["Ngách 32 Thành Công", ALLEY, [-376,151, -373,169, -382,175, -394,168]],
	"Hẻm 45 Đê La Thành": ["Hẻm 45 Giảng Võ", ALLEY, [-333,124.3, -339,144, -350,144, -349,165, -340,167]],
	"Hẻm 6 Đê La Thành": ["Hẻm 6 Ngọc Khánh", ALLEY, [-572,61, -567,45, -576,40, -591,43, -597,35]],
	"Ngõ Thái Hà": ["Ngõ Thái Hà", ALLEY, [-412,271.1, -414,292, -418,313]],
	"Ngõ Hồ Giám": ["Ngõ Hồ Giám", ALLEY, [-282,140, -322.1,126]],
	"Ngách Láng Hạ": ["Ngách Láng Hạ", ALLEY, [-421.5,250, -365,250]],
	"Ngách 67 Láng Hạ": ["Ngách 67 Láng Hạ", ALLEY, [-363,229, -383,229, -383,216, -395,211, -402,215, -402,224]],
	"Hẻm 93 Láng Hạ": ["Hẻm 93 Láng Hạ", ALLEY, [-399,250, -393,264, -380,266]],
	"Ngách Nguyên Hồng": [],
	"Ngách 38 Nguyên Hồng": ["Ngách 38 Nguyên Hồng", ALLEY, [-463,253.1, -460,264, -455,272, -460,281]],
	"Ngách 40 Nguyên Hồng": ["Ngách 40 Nguyên Hồng", ALLEY, [-491,244.4, -492,226, -505,227]],
	"Ngách 63 Trung Kính": ["Ngách 63 Trung Kính", ALLEY, [-547,224.2, -548,212, -531,202, -515.9,179.4]],
	"Ngõ Văn Chương": ["Ngõ Văn Chương", ALLEY, [-192,48, -188,92, -206,130, -196,193.6]],
	"Ngõ Thổ Quan": ["Ngõ Thổ Quan", ALLEY, [-172,185.3, -182,215, -176,240, -181,275, -181,321]],
	"Ngõ Chợ Khâm Thiên": ["Ngõ Chợ Khâm Thiên", ALLEY, [-219,211.2, -215,225, -235,255, -222,290, -228,320]],
	"Ngõ 63 Khâm Thiên": ["Ngõ 63 Khâm Thiên", ALLEY, [-206,200.7, -214,178, -230,166]],
	"Hẻm 72 Khâm Thiên": ["Hẻm 72 Khâm Thiên", ALLEY, [-224,302, -242,298, -244,279, -254,271, -254,261.9]],
	"Ngõ Trung Tả": ["Ngõ Trung Tả", ALLEY, [-268,188, -272,230, -277.6,261.8, -284,290, -278,319]],
	"Ngách Trung Tả": ["Ngách Trung Tả", ALLEY, [-235,255, -257,263, -266,252.5]],
	"Ngõ Toàn Thắng": ["Ngõ Toàn Thắng", ALLEY, [-273.8,240, -299,244]],
	"Hẻm 43 Trung Tả": ["Hẻm 43 Trung Tả", ALLEY, [-299,244, -296,230, -312,226, -305,209, -297,206]],
}
const GIANG_VO_ROADS := [
	["Giảng Võ", AVENUE, [-398,0, -398.5,58, -399,107.5, -407,145, -416.4,190, -421.5,250, -433.5,262, -460,313]],
	["Cát Linh", STREET, [-466,62, -398.5,58, -323,56]],
	["Ngọc Khánh", STREET, [-466,62, -540,62, -624,60]],
	["Ngõ 148 Giảng Võ", ALLEY, [-455,61.2, -447,74, -430,88, -399,107.5, -360,120, -322.1,126]],
	["Ngõ 22 Cát Linh", ALLEY, [-345,57, -347,74, -357,80, -350,96]],
	["Ngõ 211 Khâm Thiên", ALLEY, [-243,234, -253,221, -241,208, -251,199]],
	["Hẻm 101 Láng Hạ", ALLEY, [-364.4,262, -350,264, -344,275]],
]
## What stood in the way, as [kind, from, to, and what else changes].
const GIANG_VO_MOVED := [
	["bus_garage", [-416.4, 38.5], [-423.2, 35], {}],
	["tap_the", [-342.1, 30.3], [-342.1, 27.5], {"scale": 0.92}],
	["park", [-447.5, 222.5], [-450.5, 220.5], {"w": 32, "d": 44}],
	["park", [-575.9, 261.6], [-575.3, 266.6], {"w": 68}],
]

static func _giang_vo(m: Dictionary) -> void:
	var laid := {}
	for r in BASE_ROADS:
		laid[r[0]] = r[2]
	# they depend on one another: all or none, so nothing somebody drew here is cut in two
	for n in ["Giảng Võ", "Ngọc Khánh", "Đê La Thành", "Khâm Thiên", "Giang Văn Minh"]:
		if not m.roads.any(func(r): return r[0] == n and _same(r[2], laid[n])):
			return
	for i in range(m.roads.size() - 1, -1, -1):
		var r: Array = m.roads[i]
		if GIANG_VO.has(r[0]) and _same(r[2], laid[r[0]]):
			if GIANG_VO[r[0]].is_empty():
				m.roads.remove_at(i)
			else:
				m.roads[i] = GIANG_VO[r[0]].duplicate(true)
	m.roads.append_array(GIANG_VO_ROADS.duplicate(true))
	for v in GIANG_VO_MOVED:
		for b in m.buildings:
			if b.kind == v[0] and _same(b.at, v[1]):
				b.at = v[2].duplicate()
				b.merge(v[3], true)
	for f in m.fuels:
		if f.name == "Xăng Giảng Võ":
			f.name = "Xăng Tôn Đức Thắng"

# Version 20: Đại Cồ Việt dives under the railway and Lê Duẩn, Kim Ngưu gets its canal, Huỳnh Thúc Kháng is
# an alley, and villas, a square and a park with a lake take the place of houses.
## Streets that change: [name, course before, name, type, course now].
const SOUTH_SIDE := [
	["Huỳnh Thúc Kháng", [-323,186, -400,190, -500,190], "Ngõ 165 Giảng Võ", ALLEY, [-323,186, -400,190, -500,190]],
	["Kim Ngưu", [165,322, 168,466, 170,560], "Kim Ngưu", AVENUE, [165,322, 168,466, 170,560]],
	["Minh Khai", [74,470, 160,466, 254,470], "Minh Khai", STREET, [74,470, 168,466, 254,470]], # bends on the bridge, not just before it
	["Ngõ Trại Găng", [76,360, 124,358, 166,362, 206,360], "Ngõ Trại Găng", ALLEY, [76,360, 124,358]],
	# both used to open onto the avenue where it now goes down
	["Ngõ Thổ Quan", [-172,185.3, -182,215, -176,240, -181,275, -181,321], "Ngõ Thổ Quan", ALLEY, [-172,185.3, -182,215, -176,240, -181,275, -181,300]],
	["Ngõ Xã Đàn", [-175,321, -180,380, -174,440], "Ngõ Xã Đàn", ALLEY, [-177,342, -180,380, -174,440]],
]
const SOUTH_SIDE_ROADS := {"Ngõ Trại Găng": ["Ngõ 22 Kim Ngưu", ALLEY, [166,362, 206,360]]}
const LENIN_SQUARE := {"kind": "square", "label": "Vườn hoa Lê Nin", "at": [-184, -62.9], "turn": 8.5, "scale": 1, "w": 46, "d": 7}
const TRAI_GANG := {"kind": "park", "label": "Công viên Trại Găng", "at": [131.8, 374.6], "turn": 90, "scale": 1, "w": 27, "d": 10}
const TRAI_GANG_LIFE := [{"kind": "tai_chi", "at": [142, 385.8], "turn": 0, "scale": 1}, {"kind": "gym", "at": [149.6, 386.4], "turn": 0, "scale": 1}]
const TRAI_GANG_LAKE := [146.6, 359.5, 5.4, 20.5, true]
const SOUTH_SIDE_LANDS := [
	["grass", [-353,-109, -289.5,-109, -289.5,-102.6, -353,-103]],     # south of Ba Đình square
	["grass", [-398,-108.6, -378,-108.6, -378,-103, -398,-103.6]],     # and of the museum
	["paved", [-211.5,-73.8, -174,-65.6, -157,-62.6, -148,-61, -143,-54, -212,-61.2]],
	["grass", [135.5,334.4, 153.2,334.4, 154,390.4, 124.8,389.6, 126.6,358.8]],
]

static func _south_side(m: Dictionary) -> void:
	for q in SOUTH_SIDE:
		for i in m.roads.size():
			var r: Array = m.roads[i]
			if r[0] == q[0] and _same(r[2], q[1]):
				m.roads[i] = q.slice(2).duplicate(true)
				if SOUTH_SIDE_ROADS.has(q[0]):
					m.roads.append(SOUTH_SIDE_ROADS[q[0]].duplicate(true))
				break
	for i in range(m.buildings.size() - 1, -1, -1):
		var b: Dictionary = m.buildings[i]
		if b.kind == "park" and (_same(b.at, [-325.5, -80]) or _same(b.at, [-439.8, -84.5])):
			m.buildings.remove_at(i)
		elif b.kind == "tap_the_great" and _same(b.at, [144, 414.3]): # the avenue is wider
			b.at = [139, 414.3]
		elif b.kind == "tap_the_great" and _same(b.at, [185.6, 493.6]):
			b.at = [191.4, 493.6]
	_plant(m, [LENIN_SQUARE.duplicate(true), TRAI_GANG.duplicate(true)] + TRAI_GANG_LIFE.duplicate(true))
	if m.buildings.any(func(b): return b.at == TRAI_GANG.at):
		m.lakes.append(TRAI_GANG_LAKE.duplicate())
	m.lands = m.get("lands", [])
	m.lands.append_array(SOUTH_SIDE_LANDS.duplicate(true))

# Version 21: wide roads round the east and north, Cầu Vĩnh Tuy where Cầu Thanh Trì stood, Cầu Trần Hưng Đạo,
# Cổ Loa square to its road, and a map that ends in the south where the city does.
## Streets that change: [name, course before, what takes its place as [name, type, course]...].
const BALANCED := [
	["Cầu Vĩnh Tuy", [256,322, 271,322]],
	["Cầu Vĩnh Tuy", [505,322, 521,322]],
	["Cầu Thanh Trì", [256,556, 274,557], ["Cầu Vĩnh Tuy", STREET, [256,556, 274,557]]],
	["Cầu Thanh Trì", [543,557, 560,557], ["Cầu Vĩnh Tuy", STREET, [543,557, 560,557]]],
	# up to Cầu Nhật Tân and Cầu Tứ Liên
	["Ngõ Đại Mạch", [-524,-1033.6, -525,-995, -498,-978, -465,-978, -429,-1017], ["Ngõ Đại Mạch", ALLEY, [-534,-976, -498,-978, -465,-978, -429,-1017]]],
	["Quốc lộ 3", [-12,-768, -8,-800, -2,-862, 4,-930, 2,-1010], ["Quốc lộ 3", AVENUE, [-43,-762, -34,-785, -18,-808, -7,-830, -2,-862, 4,-930, 2,-1010]]],
	["Võ Nguyên Giáp", [-48.3,-749, -43,-762, -12,-768], ["Võ Nguyên Giáp", STREET, [-48.3,-749, -43,-762]]],
	["Võ Nguyên Giáp", [-12,-768, 165,-767, 212,-776, 239,-776, 290,-769, 352,-756, 414,-739, 451,-713, 484,-695, 660,-600, 710,-566, 732,-539, 738,-515, 740,-474],
		["Võ Nguyên Giáp", AVENUE, [-43,-762, -12,-760, 20,-766, 165,-767, 212,-776, 239,-776, 290,-769, 352,-756, 414,-739, 451,-713, 484,-695, 660,-600, 690,-560, 712,-533, 740,-520]],
		["Võ Nguyên Giáp", AVENUE, [740,-520, 740,-474]]],
	# the east side of the north bank
	["Đường Tiên Dương", [700,-973, 722,-900, 748,-800, 764,-700, 758,-600, 738,-515], ["Đường Tiên Dương", AVENUE, [700,-973, 711,-926, 723,-880, 737,-842, 748,-790, 752,-740, 753,-700, 755,-646, 750,-600, 743,-555, 740,-520]]],
	["Ngõ Lực Canh", [764,-700, 724,-700, 742,-674, 740,-657, 711,-628, 688,-581], ["Ngõ Lực Canh", ALLEY, [753,-700, 720,-700, 732,-676, 726,-655, 706,-628, 684,-568]]],
	# and across the Đuống, down to Cầu Vĩnh Tuy
	["Đường Bờ Đê", [740,-346, 742,-326, 741.5,-313, 738.5,-305, 736,-292, 733,-279, 731,-267, 729,-253.4]],
	["Đường Cánh Đồng", [521,-290, 570,-304, 620,-300, 690,-286, 745,-240, 778,-150, 785,-16, 782,70, 766,170, 716,250, 650,300, 590,328, 521,322],
		["Đường Nguyễn Văn Cừ", AVENUE, [521,-290, 616,-290, 727,-290, 785,-290]],
		["Đường Cổ Linh", AVENUE, [740,-346, 733,-320, 727,-290, 729,-264, 735,-213, 740,-150, 752,-90, 760,-35, 764,15, 764,92, 754,143, 739,193, 712,262]],
		["Đường Cổ Linh", AVENUE, [712,262, 726,295, 739,325, 750,371, 760,422, 765,473, 771,520, 772,560]],
		["Đường Thạch Bàn", AVENUE, [521,322, 552,321, 600,316, 654,295, 690,276, 712,262]]],
	["Đường Đồng Nam", [716,250, 748,330, 770,420, 778,510, 772,560, 768,600, 735,680, 680,725, 612,735]],
	["Đường Ra Đồng", [650,-158, 690,-150, 730,-162, 778,-150], ["Đường Ra Đồng", ALLEY, [650,-158, 690,-150, 740,-157]]],
	["Đường Đê Quai", [660,60, 700,70, 740,58, 782,70], ["Đường Đê Quai", ALLEY, [660,60, 700,70, 764,62]]],
	["Ngõ Cau", [598,-168, 590,-196, 606,-220, 590,-246, 612,-268, 620,-300], ["Ngõ Cau", ALLEY, [598,-168, 590,-196, 606,-220, 590,-246, 612,-268, 616,-290]]],
	["Xóm Bãi", [600,184, 612,214, 594,240, 604,268, 582,292, 590,328], ["Xóm Bãi", ALLEY, [600,184, 612,214, 594,240, 604,268, 582,292, 588,317]]],
	["Xóm Chuối", [632,396, 640,360, 624,335, 650,300], ["Xóm Chuối", ALLEY, [632,396, 640,360, 624,335, 636,302]]],
	["Ngõ Cự Khối", [527,380, 552,374, 578,390, 604,380, 632,396, 660,388, 700,400, 734,386, 762,392], ["Ngõ Cự Khối", ALLEY, [527,380, 552,374, 578,390, 604,380, 632,396, 660,388, 700,400, 754,392]]],
	["Đường Vườn Dâu", [668,446, 704,456, 738,446, 773,455], ["Đường Vườn Dâu", ALLEY, [668,446, 704,456, 763,452]]],
	# nothing south of what the map shows
	["Đường Đông Dư", [521,322, 527,380, 531,450, 545,510, 560,557, 575,610, 600,690, 612,735], ["Đường Đông Dư", STREET, [521,322, 527,380, 531,450, 545,510, 560,557, 569,590]]],
	["Ngõ Kim Lan", [575,610, 602,604, 628,620, 654,608, 684,622, 718,612, 760.6,618]],
	["Ngõ Lò Bát", [628,620, 634,648, 618,670, 632,694, 650,729.4]],
	["Ngõ Văn Đức", [587.5,650, 604,660, 618,670]],
	["Ngõ Bến Đò", [684,622, 676,650, 690,676, 680,725]],
	["Ngõ Rặng Tre", [654,608, 666,586, 674,560.1], ["Ngõ Rặng Tre", ALLEY, [674,560.1, 666,580, 652,592]]],
	# the lanes under Cầu Trần Hưng Đạo keep clear of its foot
	["Phúc Tân", [273,-194, 271,-166, 267,-125, 260,-60, 262,34, 270,115, 276,180, 278,243, 279,280],
		["Phúc Tân", ALLEY, [273,-194, 271,-166, 267,-125, 260,-60, 262,34, 268,96]], ["Phúc Tân", ALLEY, [273,147, 276,180, 278,243, 279,280]]],
]
const BALANCED_ROADS := [
	["Võ Văn Kiệt", AVENUE, [-460,-862, -482,-893, -513,-917, -532,-946, -534,-976, -516,-1004, -500,-1029.3]],
	["Cầu Trần Hưng Đạo", STREET, [246,120, 262,120]],
	["Cầu Trần Hưng Đạo", STREET, [511,120, 527.3,120]],
]
const BALANCED_BRIDGES := [["Cầu Vĩnh Tuy", 274.0, 557.0, 543.0, 557.0, PLAIN], ["Cầu Trần Hưng Đạo", 262.0, 120.0, 511.0, 120.0, ARCH]]
const CO_LOA_TURN := 28.4               ## as Võ Nguyên Giáp runs past it
const CO_LOA_LANE := [554.6,-657, 576.5,-697.5]
## More streets that go under in the rain: the east and the north of the city, and the bank across the river.
const LOW_GROUND := [
	[205, 40, 56], [190, 172, 58], [120, 372, 56], [215, -190, 58], [226, 400, 50], [318, 190, 52],
	[0, -430, 48], [96, -425, 50], [-205, -335, 56], [-330, -520, 52], [-520, -545, 54], [180, -330, 48],
	[560, -60, 70], [580, 170, 62], [600, 440, 66],
]

static func _balance(m: Dictionary) -> void:
	for q in BALANCED:
		for i in m.roads.size():
			if m.roads[i][0] == q[0] and _same(m.roads[i][2], q[1]):
				m.roads.remove_at(i)
				m.roads.append_array(q.slice(2).duplicate(true))
				break
	for i in range(m.bridges.size() - 1, -1, -1): # one that somebody moved stays
		if BASE_BRIDGES.any(func(r): return r[0] in ["Cầu Vĩnh Tuy", "Cầu Thanh Trì"] and r[0] == m.bridges[i][0] and _same(r.slice(1, 5), m.bridges[i].slice(1, 5))):
			m.bridges.remove_at(i)
	for r in BALANCED_BRIDGES:
		if not m.bridges.any(func(q): return q[0] == r[0]):
			m.bridges.append(r.duplicate())
	for r in BALANCED_ROADS:
		m.roads.append(r.duplicate(true))
	for b in m.buildings:
		if b.kind == "co_loa" and _same(b.at, CO_LOA.at) and b.get("turn", 0.0) == 0.0:
			b.turn = CO_LOA_TURN
			for r in m.roads:
				if r[0] == "Đường Cổ Loa":
					r[2] = CO_LOA_LANE.duplicate()
	m.basins.append_array(LOW_GROUND.duplicate(true))

const HOTELS := [
	{"kind": "lake_hotel", "label": "SEN HỒ TÂY", "at": [-315.8, -451.9], "turn": -148.5, "scale": 1},
	{"kind": "lake_hotel", "label": "HOA ĐÀO", "at": [-298.2, -485.1], "turn": 31.5, "scale": 1},
]
## West Lake as it was, and the shore round the isle from west to east, measured from the middle of the lake.
const WEST_LAKE := [-478, -395, 140, 125]
const ISLE := [-60,-113, -41,-117, -25,-111, -23,-104, -34,-96, -46,-79, -45,-55, -28,-37, 0,-31, 28,-37, 45,-55, 46,-79, 34,-96, 23,-104, 25,-111, 41,-117, 60,-113]
const LAID_BEFORE := ["Cầu Nhật Tân", "Cầu Tứ Liên", "Võ Nguyên Giáp", "Đê Sông Đuống"]
## What gave way when the railway moved behind the station (version 3), as [before, after].
## Saved maps get the same when they are read, unless somebody had moved the thing.
const MOVED_ROADS := {
	"Phố Đường Tàu": [[-106,560, -106,322, -106,155, -105,-24], [-150,559.5, -150,384, -154,321.4, -167,290, -167,248, -158,205, -158,60, -152,30, -131.2,0, -110,-27.5]],
	"Ngách Văn Chương": [[-206,130, -165,138, -134,134], [-206,130, -174,138, -134,134]],
	"Ngõ Thổ Quan": [[-172,186, -182,215, -165,240, -172,275, -160,321], [-172,186, -182,215, -176,240, -181,275, -181,321]],
	"Ngách Cầu Mới": [[-172,275, -222,290], [-181,275, -222,290]],
	"Ngõ Lệnh Cư": [[-165,240, -128,240], [-176,240, -128,240]],
	"Hẻm 65 Đông Tác": [[-175,451, -154,451, -151,465, -165,469, -164,482, -151,479, -150.3,498.9], [-175,451, -164,451, -162,465, -169,470, -168.5,482, -161.5,480, -161,499.3]],
	"Ngõ 35 Khâm Thiên": [[-154,184, -157,166, -172,171, -180,166], [-170,185.1, -172,166, -180,171, -185,165]],
}
const MOVED_POIS := {"ga": [[-160, 70], [-106, 70]], "f2": [[-152, 110], [-108, 112]], "f7": [[-150, 520], [-103, 520]]}
## The road past the airport before it was widened (version 6), and the lane that starts from it.
const NARROW_ROADS := [
	["Võ Nguyên Giáp", 1, [-23.5, -749, -12, -768, 165, -767, 212, -776, 239, -776, 290, -769, 352, -756, 414, -739, 453, -717, 486, -699, 662, -604, 710, -566, 732, -539, 738, -515, 740, -474, 740, -456]],
	["Đường Đông Hội", 0, [486, -699, 500, -656, 505, -617, 506, -593, 523.5, -560, 551, -527, 586, -500, 632, -484, 698, -471, 740, -474]],
]
## Parks, squares and temples that came with version 7 of the map: [kind, name, x, y, turn, width, depth, and
## how far in front of it nothing may stand].
## Saved maps get them when they are read, where nothing else has been built.
const GREENS := [
	["park", "Vườn hoa Mai Xuân Thưởng", -284.4, -269.5, -3.0, 48, 28],
	["flower_garden", "Vườn hoa Vạn Xuân", -109.3, -279.4, -4.5, 22, 28],
	["park", "Vườn hoa Lê Nin", -289, -81, 180, 108, 15],
	["square", "Vườn hoa Lý Thái Tổ", 135.2, -15.4, 76.4, 57, 29],
	["flower_garden", "Vườn hoa Con Cóc", 183.4, 61.1, 91.2, 45, 26],
	["park", "Công viên Thủ Lệ", -507.5, -44.4, 178, 28, 13],
	["park", "Công viên Láng", -575.9, 261.6, 83.3, 78, 34],
	["park", "Công viên Tuổi Trẻ", 103.5, 345.5, 180, 36, 20],
	["park", "Công viên Thống Nhất", -53, 342, 180, 118, 14],
	["park", "Công viên Thống Nhất", -100.4, 433.0, 91.5, 29, 28],
	["park", "Công viên Thành Công", -447.5, 222.5, 180, 38, 48],
	["park", "Công viên Đống Đa", -260.5, 354.6, 179.5, 30, 44],
	["park", "Công viên Nghĩa Đô", -599.3, -211.8, 94.2, 55, 17],
	["park", "Vườn hoa Yên Lãng", -479, 350.6, -87.8, 47, 17],
	["park", "Vườn hoa Ngọc Hà", -439.8, -84.5, 182.7, 78, 10],
	["square", "Quảng trường Giảng Võ", -368.5, -28.7, 178.8, 44, 38],
	["square", "Đông Kinh Nghĩa Thục", 31.1, -80, -1.8, 19, 19],
	["flower_garden", "Vườn hoa Vân Hồ", 47.5, 300, 0, 34, 17],
	["flower_garden", "Vườn hoa Tao Đàn", 121.1, 296.4, -90.9, 23, 17],
	["chua", "Chùa Láng", -586, 186, 83.3, 31, 31],
	["chua", "Chùa Quán Sứ", -64.2, 186.5, 6.3, 29, 31],
	["chua", "Đền Bạch Mã", 153.6, -149.3, -3.3, 29, 27],
	["chua", "Chùa Bộc", -440.6, 514.8, 89.1, 21, 26],
	["chua", "Chùa Liên Phái", 49.2, 495, -92.6, 32, 32],
	["chua", "Đền Voi Phục", -601.3, -32.6, 178, 21, 31],
	["chua", "Chùa Lý Quốc Sư", -11.4, -35.6, 94.6, 35, 24],
]

static func greens() -> Array:
	return GREENS.map(func(g):
		var it := {"kind": g[0], "label": g[1], "at": [g[2], g[3]], "turn": g[4], "scale": 1, "w": g[5], "d": g[6]}
		if g.size() > 7:
			it.lane = g[7]
		return it)

## Collective housing that came with version 8: [kind, estate, x, y, turn].
const ESTATES := [
	["tap_the_great", "HÀO NAM", -300.4, 157.9, 90.9], ["tap_the_great", "NGỌC KHÁNH", -489.2, 36.6, -92.7], ["tap_the_great", "VĂN CHƯƠNG", -210.7, 357.4, 89.5],
	["tap_the_great", "QUỲNH MAI", 144.0, 414.3, -178.2], ["tap_the_great", "NGHĨA TÂN", -603.3, -91.9, 91.2], ["tap_the_great", "LÁNG TRUNG", -517.0, 280.9, 99.1],
	["tap_the_great", "NGUYỄN CÔNG TRỨ", 185.6, 493.6, 88.8],
	["tap_the_long", "HOÀNG CẦU", -342.4, 222.3, -89.1], ["tap_the_long", "LÁNG HẠ", -603.7, 101.2, 88.8], ["tap_the_long", "PHÚC XÁ", 151.2, -345.3, -1.9], ["tap_the_long", "TRÚC BẠCH", -128.5, -455.5, -86.5],
	["tap_the_small", "ĐẶNG VĂN NGỮ", -243.4, 457.1, -91.9], ["tap_the_small", "THỊNH QUANG", -442.7, 369.3, 1.7], ["tap_the_small", "MAI HƯƠNG", 94.9, 483.0, 177.4],
	["tap_the_small", "YÊN PHỤ", 71.9, -347.3, -92.3], ["tap_the_small", "LINH QUANG", -207.5, 294.5, 159.9],
]

static func estates() -> Array:
	return ESTATES.map(func(e): return {"kind": e[0], "at": [e[2], e[3]], "turn": e[4], "scale": 1})

## Version 22: the block between Tây Sơn and Phạm Ngọc Thạch is one estate, round the park.
const NAM_DONG := [
	["tap_the_great", -298.2, 343.4, -179, 1], ["tap_the_small", -307.1, 365.2, 91, 1], ["tap_the_small", -291.2, 365.2, -91, 1],
	["tap_the_long", -239.2, 354.4, -87.6, 0.82],
	["tap_the_great", -294.2, 398.2, -88, 1], ["tap_the_small", -291.6, 420.6, 2, 0.95],
	["tap_the_small", -269.6, 405.6, 91, 0.85], ["tap_the_small", -268.2, 420.9, 91, 0.82],
	["tap_the_long", -242.4, 407.4, -87.6, 0.92],
]

static func nam_dong() -> Array:
	return NAM_DONG.map(func(e): return {"kind": e[0], "at": [e[1], e[2]], "turn": e[3], "scale": e[4]})

## And Văn Miếu has its whole block, between the four streets round it.
static func _van_mieu(m: Dictionary) -> void:
	for b in m.buildings:
		if b.kind == "temple_of_literature" and Vector2(b.at[0], b.at[1]).distance_to(Vector2(-265, 2)) < 40.0:
			b.at = [-272, 2]
			b.turn = 0
			b.scale = 1

## Gives a map from before version 8 its new collective housing, and the three old blocks that are low and yellow now.
static func _settle(m: Dictionary) -> void:
	for was in BASE_BUILDINGS:
		if was[0] == "tap_the_long":
			for b in m.buildings:
				if b.kind == "tap_the" and _same(b.at, [was[1], was[2]]):
					b.kind = was[0]
	_plant(m, estates())

## A map from before version 10 had a skyscraper where the stadium is. One that somebody moved stays.
static func _kick_off(m: Dictionary) -> void:
	for b in m.buildings:
		if b.kind == "glass_tower" and _same(b.at, [-440, -31]):
			var had: int = m.buildings.size()
			var others: Array = m.buildings.filter(func(o): return not is_same(o, b))
			var trial := {"buildings": others.duplicate(), "lands": m.get("lands", []), "lakes": m.lakes}
			_plant(trial, [{"kind": "stadium", "at": [-433.5, -31], "turn": 180, "scale": 1}])
			if trial.buildings.size() == had: # there is room for it
				b.merge(trial.buildings[-1], true)
			return

## Gives a map from before version 7 its parks and temples, or whatever else came later.
static func _plant(m: Dictionary, new := greens()) -> void:
	var taken := CollisionGrid.new()
	for b in m.buildings:
		if Landmarks.KINDS.has(b.kind):
			var q := Landmarks.plot(b)
			taken.add(q[0], q[1], q[2])
	for l in m.get("lands", []):
		var box := Lands.bounds(Lands.shape(l))
		taken.add(box.get_center(), Vector2.RIGHT, box.size * 0.5)
	for g in new:
		var q := Landmarks.plot(g)
		if not taken.overlaps(q[0], q[1], q[2]) and not m.lakes.any(func(l): return in_lake(l, q[0], 4.0)):
			m.buildings.append(g)

## Version 12: both northern bridges run the same way, West Lake gets its isle and its old lanes, and
## alleys nobody had named are called after the street they open onto.
static func _lakeside(m: Dictionary) -> void:
	for r in m.roads:
		if r[0] == "Võ Nguyên Giáp" and r[2].size() >= 4 and _same(r[2].slice(0, 2), [-23.5, -749]):
			r[2] = [-48.3, -749, -43, -762] + r[2].slice(2)
	m.buildings = m.buildings.filter(func(b): return not (b.kind == "park" and b.get("label", "") == "Công viên Hồ Tây" and _same(b.at, [-336, -483])))
	var isle := false
	for l in m.lakes:
		if l.size() < 6 and _same(l.slice(0, 4), WEST_LAKE):
			_raise_isle(l)
			isle = true
	for r in LAKE_ROADS:
		if (isle or not "Đặng Thai Mai" in r[0]) and not m.roads.any(func(q): return q[0] == r[0]):
			m.roads.append(r.duplicate(true))
	if isle:
		for b in m.buildings: # its gate looks up the road
			if b.kind == "tay_ho_temple" and Vector2(b.at[0], b.at[1]).distance_to(Vector2(-478, -471)) < 14.0:
				b.at = [-478, -471]
				b.turn = 180.0
	_plant(m, HOTELS.duplicate(true))
	name_alleys(m.roads)

static func _by_the_airport(m: Dictionary) -> void:
	if not m.roads.any(func(r): return r[0] == DYKE_LANE[0]):
		m.roads.append(DYKE_LANE.duplicate(true))
	for k in AIRPORT_PLACES:
		for p in AIRPORT_PLACES[k]:
			if not m[k].any(func(q): return q.id == p.id):
				m[k].append(p.duplicate(true))

static func _raise_isle(l: Array) -> void:
	var c := Vector2(l[0], l[1])
	var p := PackedVector2Array()
	for a in [0, 30, 60, 90, 120, 150, 180, 210, 235]:
		p.append(c + Vector2.from_angle(deg_to_rad(a)) * Vector2(l[2], l[3]))
	for i in range(0, ISLE.size(), 2):
		p.append(c + Vector2(ISLE[i], ISLE[i + 1]))
	for a in [305, 330]:
		p.append(c + Vector2.from_angle(deg_to_rad(a)) * Vector2(l[2], l[3]))
	reshape_lake(l, p)

## "Ngõ Mới 3" and the like become "Ngõ 41 Khâm Thiên".
static func name_alleys(roads: Array) -> void:
	for i in roads.size():
		var n: String = roads[i][0]
		if int(roads[i][1]) == ALLEY and (n == "Ngõ Mới" or n.begins_with("Ngõ Mới ") and n.trim_prefix("Ngõ Mới ").is_valid_int()):
			roads[i][0] = alley_name(roads, i)

## What an alley is called: the street it opens onto, over other alleys if need be, and a house number there.
static func alley_name(roads: Array, i: int) -> String:
	var seen := {i: true}
	var now := [i]
	while not now.is_empty():
		var next := []
		for a in now:
			for j in roads.size():
				if seen.has(j):
					continue
				var at := _meets(roads[a][2], roads[j][2])
				if at < 0.0:
					continue
				seen[j] = true
				if int(roads[j][1]) == ALLEY:
					next.append(j)
				elif not roads[j][0].begins_with("Cầu "):
					var no := maxi(1, int(at / 4.0)) * 2 + i % 2
					while roads.any(func(r): return r[0] == "Ngõ %d %s" % [no, roads[j][0]]):
						no += 2
					return "Ngõ %d %s" % [no, roads[j][0]]
		now = next
	return roads[i][0]

## How far along `b` the road `a` meets it, or -1.
static func _meets(a: Array, b: Array) -> float:
	var far := 0.0
	for j in range(0, b.size() - 2, 2):
		var p := Vector2(b[j], b[j + 1])
		var q := Vector2(b[j + 2], b[j + 3])
		for i in range(0, a.size() - 2, 2):
			var on := Geometry2D.get_closest_points_between_segments(Vector2(a[i], a[i + 1]), Vector2(a[i + 2], a[i + 3]), p, q)
			if on[0].distance_to(on[1]) < 1.0:
				return far + p.distance_to(on[1])
		far += p.distance_to(q)
	return -1.0

const VERSION := 22
## Phúc Tân's shore, north to south as x, z. The land behind it reaches back to the dyke wall.
const BANK := [262,-366, 292,-346, 326,-326, 342,-296, 344,-254, 343,-216, 338,-180, 338,-150, 341,-90, 345,-24, 348,36, 347,90, 343,146, 338,201, 339,250, 338,322, 336,360, 340,400, 336,440, 333,472, 326,504, 318,536, 304,562, 288,578]
## Flyovers as ["avenue it follows|its name", x, y of the junction it crosses]; one that passes over other
## junctions too also says where its feet are and how long its ramps.
const FLYOVERS := [
	["Trường Chinh|Cầu vượt Ngã Tư Sở", -330, 556],
	["Nghi Tàm, Yên Phụ|Cầu vượt An Dương", -250, -500],
	["Đại Cồ Việt|Cầu vượt Phố Huế", 78, 322, 32, 322, 128, 322, 27.0],
]
## Junctions where traffic goes round an island, by where they are.
const ROUNDABOUTS := [[-282.5, -94]]
## Streets with a barrier at either end, as [name, x, y of a spot on the stretch]: nothing drives there.
const CLOSED := [["Hùng Vương", -365, -168]]
## Underpasses, in the same way; with a second spot, under every junction from the first to the second.
const TUNNELS := [
	["Đại Cồ Việt|Hầm chui Kim Liên", -154, 321.4, -125, 322],
]
## Avenues with water down the middle, see Canal.
const CANALS := ["Kim Ngưu"]
const DYKE := [240,-360, 262,-290, 250,-200, 236,-60, 240,60, 252,180, 256,322, 253,440, 256,562]
const LIMITS := [-645,-255, -672,-385, -654,-512, -648,-560, -614,-608, -564,-608, -540,-584, -430,-584, -334,-563, -252,-517, -130,-517, 4,-492,
	157,-446, 253,-366, 273,-285, 246,-60, 250,60, 262,180, 266,322, 266,575, -596,578, -630,440, -616,318, -640,130, -643,-60]

const SHOP_SIGNS := [
	"PHỞ BÒ", "BÚN CHẢ", "CÀ PHÊ", "BIA HƠI", "TẠP HÓA", "SỬA XE", "CẮT TÓC", "BÁNH MÌ",
	"NHÀ THUỐC", "KHÁCH SẠN", "TRÀ ĐÁ", "CHẢ CÁ", "BÁNH CUỐN", "XÔI CHÈ", "QUẦN ÁO", "GIÀY DÉP",
	"VÀNG BẠC", "ĐIỆN THOẠI", "CƠM RANG", "LẨU NƯỚNG", "PHỞ GÀ", "HOA TƯƠI", "SÁCH CŨ", "KARAOKE",
	"TRÀ SỮA", "BÚN BÒ HUẾ", "ỐC NÓNG", "PHOTOCOPY", "VĂN PHÒNG", "ĐỒ GỖ", "MAY ĐO", "KEM TRÀNG TIỀN",
	"BÁNH TÔM HỒ TÂY", "CHÁO SƯỜN", "NƯỚC MÍA", "BÚN ĐẬU", "NEM RÁN", "CÀ PHÊ TRỨNG", "NET CỎ", "GIẶT LÀ",
	"NHA KHOA", "XE ĐẠP", "RƯỢU BIA", "LAPTOP CŨ", "THUỐC NAM", "GỐM SỨ", "TRANH TƯỜNG", "CHÈ BƯỞI",
]

static var _lines := {}
## A smooth line through the points of one of the shores above.
static func shoreline(raw: Array) -> PackedVector2Array:
	if _lines.has(raw[1]):
		return _lines[raw[1]]
	var p := []
	for i in range(0, raw.size(), 2):
		p.append(Vector2(raw[i], raw[i + 1]))
	var out := PackedVector2Array()
	for i in p.size() - 1:
		for j in 4:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], j / 4.0))
	out.append(p[-1])
	_lines[raw[1]] = out
	return out

static var _lands: Array = []
## The land across the river in one piece each: the villages' side, the airport's, and the strip south of the city.
static func far_lands() -> Array:
	if _lands.is_empty():
		var a := shoreline(FAR).duplicate()
		a.append(Vector2(1400, 1400))
		var b := shoreline(FAR_NORTH).duplicate()
		b.append_array([Vector2(-1300, -1800), Vector2(1400, -1800)])
		var c := shoreline(NEAR_SOUTH).duplicate()
		c.append_array([Vector2(240, 1400), Vector2(240, 960), Vector2(278, 960)])
		if TamDao.on: # the river from the hills
			var parts := Geometry2D.clip_polygons(b, TamDao.band())
			for p in parts:
				if p == parts[0] or FarBank.area(p) > FarBank.area(b):
					b = p
		_lands = [a, b, c]
	return _lands

## The Red River or the Đuống. The shanty quarter has a bank of its own.
static func in_river(p: Vector2) -> bool:
	if p.y < TamDao.FOOT or TamDao.on_bridge(p):
		return false
	return not FarBank.dry(p) if across(p) else p.x < 278.0 and p.y < Outskirts.south(p.x)

static var _city := PackedVector2Array()
## Ground that can be ridden however far the next street is: the city with its lake shores, and
## the fields across the river, as far as the map goes. Walls and water have kerbs of their own.
static func open_land(p: Vector2) -> bool:
	if not WORLD.has_point(p):
		return false
	if p.y < TamDao.FOOT:
		return TamDao.on and TamDao.open(p)
	if across(p):
		return FarBank.dry(p, 1.5)
	if _city.is_empty():
		for i in range(0, LIMITS.size(), 2):
			_city.append(Vector2(LIMITS[i], LIMITS[i + 1]))
	return Geometry2D.is_point_in_polygon(p, _city)

## The centre line of the dyke road at a given z.
static func dyke(z: float) -> float:
	for i in range(0, DYKE.size() - 2, 2):
		if z <= DYKE[i + 3] or i == DYKE.size() - 4:
			return lerpf(DYKE[i], DYKE[i + 2], (z - DYKE[i + 1]) / (DYKE[i + 3] - DYKE[i + 1]))
	return DYKE[0]

## Across the Red River: the villages to the east, the airport and its road to the north.
static func across(p: Vector2) -> bool:
	return p.x > 430.0 or p.y < -660.0

static func district_of(p: Vector2) -> int:
	if p.y < TamDao.FOOT:
		return TamDao.DISTRICT
	if across(p):
		return 8
	if p.x > 246.0 and p.y > -366.0 and p.y < 572.0 and p.x > dyke(p.y) + 12.0:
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
const DISTRICT_COLORS := [Color("f2a83b"), Color("6fc3df"), Color("e0665c"), Color("8fce5a"), Color("4fc9a8"), Color("b48be8"), Color("e58fc0"), Color("c9a27a"), Color("b6cf4a"), Color("7fd0a8")] ## the last is Tam Đảo, which is no district of Hanoi


# ---------------------------------------------------------------- the map in use
## The built-in map above, unless the map editor has saved another one.
const FILE := "res://data/map.json"
const SPARE := "user://map.json"       ## where an exported game has to keep it
const ORIGINAL := "res://data/original.json"   ## the player's own original, if they made one
const SPARE_ORIGINAL := "user://original.json"
const DEPOTS := {"warehouse": "warehouses", "garage": "garages", "fuel": "fuels"}
static var ROADS: Array = []           ## [name, type, [x, y, x, y, ...]]
static var WAREHOUSES: Array = []
static var GARAGES: Array = []

## Places to sleep. rent: a night, price: to buy, rest: how much further a night's sleep there takes you.
const HOMES := [
	{"id": "ngatuso", "name": "Nhà Trọ Ngã Tư Sở", "at": [-560, 505], "rent": 0, "price": 0, "rest": 1.0, "floors": 3, "wall": "e3c98f", "roof": "tile", "text": "Your first room, always free."},
	{"id": "tro", "name": "Phòng Trọ Bạch Mai", "at": [110, 460], "rent": 30, "price": 900, "rest": 0.9, "floors": 2, "wall": "c9b184", "roof": "tin", "text": "A bed, a fan, thin walls."},
	{"id": "tapthe", "name": "Tập Thể Khâm Thiên", "at": [-190, 150], "rent": 60, "price": 1900, "rest": 1.0, "floors": 5, "wall": "d8b15e", "roof": "flat", "text": "An old block near the station."},
	{"id": "lang", "name": "Chung Cư Cầu Giấy", "at": [-440, 60], "rent": 75, "price": 2300, "rest": 1.05, "floors": 8, "wall": "d5dbe0", "roof": "flat", "text": "A small new flat with a lift."},
	{"id": "vuon", "name": "Nhà Vườn Long Biên", "at": [470, 30], "rent": 50, "price": 1700, "rest": 1.15, "floors": 1, "wall": "efe3c2", "roof": "tile", "text": "Quiet garden, long way to work."},
	{"id": "phoco", "name": "Nhà Ống Phố Cổ", "at": [70, -190], "rent": 110, "price": 3800, "rest": 1.1, "floors": 4, "wall": "e9c46a", "roof": "tile", "text": "In the middle of everything."},
	{"id": "hotay", "name": "Biệt Thự Hồ Tây", "at": [-290, -330], "rent": 150, "price": 5200, "rest": 1.25, "floors": 3, "wall": "f4efe2", "roof": "tile", "text": "Lake breeze, and you sleep like a log."},
	{"id": "sanbay", "name": "Nhà Nghỉ Sân Bay", "at": [-340, -994], "rent": 45, "price": 1500, "rest": 1.0, "floors": 4, "wall": "bcd6de", "roof": "flat", "text": "By the airport road, planes overhead."},
]
const FIRST_HOME := "ngatuso"          ## free, for as long as you like, so there is always a bed

static func home(id: String) -> Dictionary:
	for h in HOMES:
		if h.id == id:
			return h
	return HOMES[0]
static var FUELS: Array = []
static var LAKES: Array = []
static var BASINS: Array = []
static var BUILDINGS: Array = []       ## {kind, at, turn, scale} and, for houses, {w, d, floors}
static var CLEARED: Array = []         ## [x, y] of ordinary houses taken away in the editor
static var LANDS: Array = []           ## [kind, [x, y, ...]] of ground drawn in the editor, see lands.gd
static var BRIDGES: Array = []         ## as BASE_BRIDGES
static var AIRPORT := {}               ## {at, turn}, see airport.gd
static var custom := false
static var file := FILE                 ## tests point this elsewhere
static var original := ORIGINAL         ## and this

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
	apply(built_in())
	custom = false

## The map to go back to: the one made the original in the editor, else the built-in city.
static func base() -> Dictionary:
	for f in [original] if OS.has_feature("editor") else [SPARE_ORIGINAL, original]:
		if FileAccess.file_exists(f):
			var m := read(f)
			if not m.is_empty():
				return m
	return built_in()

static func has_original() -> bool:
	return FileAccess.file_exists(original) or not OS.has_feature("editor") and FileAccess.file_exists(SPARE_ORIGINAL)

static func built_in() -> Dictionary:
	var things := []
	for b in BASE_BUILDINGS:
		things.append({"kind": b[0], "at": [b[1], b[2]], "turn": b[3], "scale": b[4]})
	things.append_array(greens() + estates() + Civic.places() + [BusGarage.place()])
	var m := {"version": VERSION, "cleared": [], "lands": [], "bridges": BASE_BRIDGES.duplicate(true), "airport": BASE_AIRPORT.duplicate(true), "roads": (BASE_ROADS + NEW_ROADS + SOUTH_ROADS).duplicate(true), "lakes": BASE_LAKES.duplicate(true), "basins": BASE_BASINS.duplicate(true), "buildings": things,
		"warehouses": BASE_WAREHOUSES.duplicate(true), "garages": (BASE_GARAGES + SOUTH_PLACES.garages).duplicate(true), "fuels": (BASE_FUELS + SOUTH_PLACES.fuels).duplicate(true)}
	_lakeside(m)
	_by_the_airport(m)
	_go_north(m)
	_over_nhat_tan(m)
	_new_blocks(m)
	_ba_dinh(m)
	_giang_vo(m)
	_south_side(m)
	_balance(m)
	_plant(m, nam_dong())
	_van_mieu(m)
	return m

static func current() -> Dictionary:
	return {"version": VERSION, "bridges": BRIDGES.duplicate(true), "airport": AIRPORT.duplicate(true), "cleared": CLEARED.duplicate(true), "lands": LANDS.duplicate(true), "roads": ROADS.duplicate(true), "lakes": LAKES.duplicate(true), "basins": BASINS.duplicate(true), "buildings": BUILDINGS.duplicate(true),
		"warehouses": _own(WAREHOUSES), "garages": _own(GARAGES), "fuels": _own(FUELS)}

## Without the places at the foot of the mountains, which are not part of a saved map.
static func _own(all: Array) -> Array:
	return all.filter(func(q): return not q.id.begins_with("td_")).duplicate(true)

static func apply(m: Dictionary) -> void:
	ROADS = m.roads
	for r in ROADS:
		r[1] = int(r[1]) # JSON only knows floats
	LAKES = m.lakes
	BASINS = m.basins
	BUILDINGS = m.buildings
	TamDao.on = ROADS.any(func(r): return Vector2(r[2][0], r[2][1]).distance_to(TamDao.START) < 14.0 or Vector2(r[2][-2], r[2][-1]).distance_to(TamDao.START) < 14.0)
	_lands = []
	FarBank._dry = {}
	TamDao.read()
	WAREHOUSES = _own(m.warehouses) + (TamDao.PLACES.warehouses if TamDao.on else [])
	GARAGES = _own(m.garages) + (TamDao.PLACES.garages if TamDao.on else [])
	FUELS = _own(m.fuels) + (TamDao.PLACES.fuels if TamDao.on else [])
	CLEARED = m.get("cleared", []) # maps from before houses could be removed
	LANDS = m.get("lands", [])
	BRIDGES = m.get("bridges", BASE_BRIDGES.duplicate(true))
	for r in BRIDGES:
		r[5] = int(r[5])
	put_airport(m.get("airport", BASE_AIRPORT).duplicate(true))

static func put_airport(a: Dictionary) -> void:
	AIRPORT = a
	Airport.put(Vector2(a.at[0], a.at[1]), deg_to_rad(a.turn))

## Reads a saved map; {} when the file is broken, so the game falls back to the built-in one.
static func read(path: String) -> Dictionary:
	var m = JSON.parse_string(FileAccess.get_file_as_string(path))
	if m is Dictionary:
		var whole := true
		for k in ["roads", "lakes", "basins", "buildings", "warehouses", "garages", "fuels"]:
			whole = whole and m.get(k) is Array
		if whole and m.roads.size() > 0 and m.warehouses.any(func(w): return w.id == "ga"):
			if m.get("version", 1) < 4:
				m.roads = m.roads.filter(func(r): return not r[0] in LAID_BEFORE)
				m.roads.append_array(NEW_ROADS.duplicate(true))
			if m.get("version", 1) < 5:
				m.roads.append_array(SOUTH_ROADS.duplicate(true))
				for k in SOUTH_PLACES:
					m[k].append_array(SOUTH_PLACES[k].duplicate(true))
			if m.get("version", 1) < 6:
				_widen(m)
			if m.get("version", 1) < 7:
				_plant(m)
			if m.get("version", 1) < 8:
				_settle(m)
			if m.get("version", 1) < 9:
				_plant(m, Civic.places())
			if m.get("version", 1) < 10:
				_kick_off(m)
			if m.get("version", 1) < 11:
				_plant(m, [BusGarage.place()])
			if m.get("version", 1) < 12:
				_lakeside(m)
			if m.get("version", 1) < 13:
				_by_the_airport(m)
			if not m.get("bridges") is Array: # version 14: before that they could not be changed
				m.bridges = BASE_BRIDGES.duplicate(true)
			if not m.get("airport") is Dictionary:
				m.airport = BASE_AIRPORT.duplicate(true)
			if m.get("version", 1) < 15:
				_go_north(m)
			if m.get("version", 1) < 16:
				_over_nhat_tan(m)
			if m.get("version", 1) < 17:
				_new_blocks(m)
			if m.get("version", 1) < 18:
				_ba_dinh(m)
			if m.get("version", 1) < 19:
				_giang_vo(m)
			if m.get("version", 1) < 20:
				_south_side(m)
			if m.get("version", 1) < 21:
				_balance(m)
			if m.get("version", 1) < 22:
				_plant(m, nam_dong())
				_van_mieu(m)
			if m.get("version", 1) < 3:
				_move_railway(m)
			m.version = VERSION
			return m
	push_warning("%s is not a usable map" % path)
	return {}

## Swaps the narrow airport road for the wide one, unless somebody had changed its course.
static func _widen(m: Dictionary) -> void:
	for was in NARROW_ROADS:
		for i in m.roads.size():
			if m.roads[i][0] == was[0] and _same(m.roads[i][2], was[2]):
				m.roads.remove_at(i)
				m.roads.append_array(NEW_ROADS.filter(func(r): return r[0] == was[0]).duplicate(true))
				break

static func _move_railway(m: Dictionary) -> void:
	for r in m.roads:
		var q: Array = MOVED_ROADS.get(r[0], [])
		if not q.is_empty() and (r[0].ends_with("Đường Tàu") or _same(r[2], q[0])):
			r[2] = q[1].duplicate()
	for k in ["warehouses", "garages", "fuels"]:
		for p in m[k]:
			if MOVED_POIS.has(p.id) and _same(p.at, MOVED_POIS[p.id][0]):
				p.at = MOVED_POIS[p.id][1].duplicate()

static func _same(a: Array, b: Array) -> bool:
	return a.size() == b.size() and range(a.size()).all(func(i): return absf(a[i] - b[i]) < 0.5)

## Writes the map, one item per line so that changes are easy to follow. Keeps the last version as .bak.
static func write(m: Dictionary, path := file) -> bool:
	if path == FILE and not OS.has_feature("editor"):
		path = SPARE
	elif path == ORIGINAL and not OS.has_feature("editor"):
		path = SPARE_ORIGINAL
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	var parts := PackedStringArray(["\"version\": %d" % VERSION])
	parts.append("\"airport\": " + JSON.stringify(m.get("airport", BASE_AIRPORT)))
	for k in ["roads", "bridges", "lakes", "basins", "buildings", "warehouses", "garages", "fuels", "cleared", "lands"]:
		var rows: Array = m.get(k, []).map(func(x): return "  " + JSON.stringify(x))
		parts.append("\"%s\": [\n%s\n ]" % [k, ",\n".join(PackedStringArray(rows))])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("{\n " + ",\n ".join(parts) + "\n}\n")
	f.close()
	return true

## Where a street of this half width gets wet, or INF.
static func _wet(shore: PackedVector2Array, a: Vector2, b: Vector2, half: float) -> Vector2:
	if Geometry2D.is_point_in_polygon(a, shore):
		return a
	for i in shore.size():
		var q := Geometry2D.get_closest_points_between_segments(a, b, shore[i], shore[(i + 1) % shore.size()])
		if q[0].distance_to(q[1]) < half:
			return q[1]
	return Vector2.INF

# A lake is [x, y, half width, half length, willows], an oval; a sixth item holds the
# corners of one that was reshaped, as x, y pairs in halves of its width and length.

## The corners to pull at: those of a reshaped lake, or eight round an oval.
static func lake_corners(l: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := Vector2(l[0], l[1])
	var r := Vector2(l[2], l[3])
	if l.size() > 5:
		for i in range(0, l[5].size(), 2):
			out.append(c + Vector2(l[5][i], l[5][i + 1]) * r)
	else:
		for i in 8:
			out.append(c + Vector2.from_angle(TAU * i / 8.0) * r)
	return out

static func reshape_lake(l: Array, p: PackedVector2Array) -> void:
	var box := Lands.bounds(p)
	var c := box.get_center()
	var r := (box.size * 0.5).max(Vector2(2, 2))
	l.resize(6)
	l[0] = snappedf(c.x, 0.01)
	l[1] = snappedf(c.y, 0.01)
	l[2] = snappedf(r.x, 0.01)
	l[3] = snappedf(r.y, 0.01)
	l[5] = []
	for q in p:
		l[5].append(snappedf((q.x - l[0]) / l[2], 0.0001))
		l[5].append(snappedf((q.y - l[1]) / l[3], 0.0001))

## The shore, rounded between the corners, clockwise on the map; `grow` metres further out.
static func lake_shape(l: Array, grow := 0.0, n := 40) -> PackedVector2Array:
	var out := PackedVector2Array()
	if l.size() < 6:
		for i in n:
			out.append(Vector2(l[0], l[1]) + Vector2.from_angle(TAU * i / n) * Vector2(l[2] + grow, l[3] + grow))
		return out
	var p := lake_corners(l)
	var k := p.size()
	for i in k:
		for j in 6:
			out.append(p[i].cubic_interpolate(p[(i + 1) % k], p[(i + k - 1) % k], p[(i + 2) % k], j / 6.0))
	if Geometry2D.is_polygon_clockwise(out):
		out.reverse()
	if grow > 0.0:
		var best := out
		for q in Geometry2D.offset_polygon(out, grow, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(q) and FarBank.area(q) > FarBank.area(best):
				best = q
		return best
	return out

static func in_lake(l: Array, p: Vector2, grow := 0.0) -> bool:
	if l.size() < 6 or grow == 0.0 and absf(p.x - l[0]) > l[2] * 1.3:
		return ((p - Vector2(l[0], l[1])) / Vector2(l[2] + grow, l[3] + grow)).length() < 1.0
	if absf(p.x - l[0]) > l[2] * 1.3 + grow or absf(p.y - l[1]) > l[3] * 1.3 + grow:
		return false
	var s := lake_shape(l)
	if Geometry2D.is_point_in_polygon(p, s):
		return true
	return grow > 0.0 and range(s.size()).any(func(i): return Geometry2D.get_closest_point_to_segment(p, s[i], s[(i + 1) % s.size()]).distance_to(p) < grow)

## A way round the water. at(angle) gives [the spot on the shore, straight out from it].
class Shore:
	var c: Vector2
	var r: Vector2
	var pts := PackedVector2Array()     ## empty for an oval
	var outs := PackedVector2Array()
	var far := PackedFloat32Array()     ## metres walked at each point
	var total := 0.0
	func _init(centre: Vector2, radii: Vector2, shape := PackedVector2Array()) -> void:
		c = centre
		r = radii
		pts = shape
		for i in pts.size():
			far.append(total)
			total += pts[i].distance_to(pts[(i + 1) % pts.size()])
			outs.append((pts[(i + 1) % pts.size()] - pts[i - 1 if i > 0 else pts.size() - 1]).normalized().orthogonal())
	func at(a: float) -> Array:
		if pts.is_empty():
			var u := Vector2.from_angle(a)
			return [c + u * r, (u * Vector2(r.y, r.x)).normalized()]
		var d := fposmod(a / TAU, 1.0) * total
		var i := clampi(far.bsearch(d, false) - 1, 0, pts.size() - 1)
		var j := (i + 1) % pts.size()
		var t := (d - far[i]) / maxf(0.01, pts[i].distance_to(pts[j]))
		return [pts[i].lerp(pts[j], t), outs[i].lerp(outs[j], t).normalized()]
	## The shore's own points, moved `out` metres away from the water.
	func rim(out: float) -> PackedVector2Array:
		var ring := PackedVector2Array()
		if pts.is_empty():
			var n := 72 if length() < 300.0 else 144
			for i in n:
				var u := at(TAU * i / n)
				ring.append(u[0] + u[1] * out)
			return ring
		for i in pts.size():
			var on := (pts[(i + 1) % pts.size()] - pts[i]).normalized()
			ring.append(pts[i] + outs[i] * out / clampf(outs[i].dot(on.orthogonal()), 0.6, 1.0))
		return ring
	## Metres of shore for each radian at this spot.
	func pace(a: float) -> float:
		return total / TAU if not pts.is_empty() else (Vector2(-sin(a), cos(a)) * r).length()
	func length() -> float:
		return total if not pts.is_empty() else PI * (r.x + r.y)

static func shore_of(l: Array) -> Shore:
	return Shore.new(Vector2(l[0], l[1]), Vector2(l[2], l[3]), lake_shape(l) if l.size() > 5 else PackedVector2Array())

## The old lanes by West Lake.
static func old_lane(name: String) -> bool:
	return name.ends_with("Xuân Diệu") or name.ends_with("Đặng Thai Mai")

const HEADROOM := [3.9, 4.4, 4.4]      ## metres from an alley, a street or an avenue up to a bridge over it
## What a bridge gets in the way of, as [text, where], or [].
static func too_low(g: RoadGraph, d: RoadGraph.Edge) -> Array:
	for e in g.edges:
		if e.id == d.id:
			continue
		if e.a in [d.a, d.b] or e.b in [d.a, d.b]: # they meet at a junction: two decks must part at once
			var n := e.a if e.a in [d.a, d.b] else e.b
			if e.deck and not e.under and (e.dir if e.a == n else -e.dir).dot(d.dir if d.a == n else -d.dir) > 0.9:
				return ["%s runs into %s" % [d.name, "the railway" if e.lane else e.name], g.nodes[n]]
			continue
		if e.deck and not e.under:
			var q := Geometry2D.get_closest_points_between_segments(d.pa, d.pb, e.pa, e.pb)
			if q[0].distance_to(q[1]) < d.half + e.half + 1.0 and e.lane:
				return ["%s runs into the railway" % d.name, q[0]]
			if q[0].distance_to(q[1]) < d.half + e.half + 1.0:
				return ["%s runs into %s" % [d.name, e.name], q[0]]
			continue
		var x = Geometry2D.segment_intersects_segment(d.pa, d.pb, e.pa, e.pb)
		if x != null and d.lift((x - d.pa).dot(d.dir)) - Terrain.h(x) < HEADROOM[e.type]:
			return ["%s is too low over %s" % [d.name, e.name], x]
	for line: PackedVector2Array in [Train.LINE, Train.branch()]:
		for i in line.size() - 1:
			var q := Geometry2D.get_closest_points_between_segments(d.pa, d.pb, line[i], line[i + 1])
			if q[0].distance_to(q[1]) < d.half + 3.0:
				return ["%s runs into the railway" % d.name, q[0]]
	return []

## Why the airport cannot stand where it is, as [text, where], or [].
static func airport_trouble() -> Array:
	var c := Airport.at(Airport.LAND.get_center())
	var half := Airport.LAND.size * 0.5
	var ring := PackedVector2Array([c - Airport.EAST * half.x - Airport.SOUTH * half.y, c + Airport.EAST * half.x - Airport.SOUTH * half.y, c + Airport.EAST * half.x + Airport.SOUTH * half.y, c - Airport.EAST * half.x + Airport.SOUTH * half.y])
	for i in 4:
		for j in 8:
			var p := ring[i].lerp(ring[(i + 1) % 4], j / 8.0)
			if not across(p) or not FarBank.dry(p, 1.0) or p.x > 1180.0 or p.y > 1150.0 or p.y < -1480.0 or p.x < WORLD.position.x: # the runway may reach past the edge of the map
				return ["The airport needs dry land over the river", p]
	var land := CollisionGrid.new()
	land.add(c, Airport.EAST, half - Vector2.ONE * 0.2)
	var near := false
	var door := Airport.at(Vector2(Airport.HALL.x, Airport.LAND.end.y))
	if not CITY.grow(-8.0).has_point(door):
		return ["The airport's front is off the map", door]
	for r in ROADS + BRIDGES.map(func(q): return [q[0], STREET, q.slice(1, 5)]):
		var pts := CityBuilder.points(r[2])
		for i in pts.size() - 1:
			var d := pts[i + 1] - pts[i]
			if d.length() < 0.1:
				continue
			if r[1] > ALLEY and land.overlaps((pts[i] + pts[i + 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5, RoadGraph.HALF[r[1]])): # lanes end at its fence, see RoadGraph.build
				return ["%s runs through the airport" % r[0], Geometry2D.get_closest_point_to_segment(c, pts[i], pts[i + 1])]
			near = near or r[1] > ALLEY and Geometry2D.get_closest_point_to_segment(door, pts[i], pts[i + 1]).distance_to(door) < RoadGraph.HALF[r[1]] + 14.0
	for line: PackedVector2Array in [Train.LINE, Train.branch()]:
		for i in line.size() - 1:
			var d := line[i + 1] - line[i]
			if land.overlaps((line[i] + line[i + 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5, 6.0)):
				return ["The railway runs through the airport", c]
	for b in BUILDINGS:
		if Landmarks.KINDS.has(b.kind):
			var q := Landmarks.plot(b, true)
			if land.overlaps(q[0], q[1], q[2]):
				return ["%s stands on the airport" % Landmarks.KINDS[b.kind].name, q[0]]
	for ground: PackedVector2Array in LANDS.map(func(l): return Lands.shape(l)) + LAKES.map(func(l): return lake_shape(l)):
		if not Geometry2D.intersect_polygons(ground, ring).is_empty():
			return ["A field or lake lies on the airport", Lands.bounds(ground).get_center()]
	if not near:
		return ["The airport's front needs a street", door]
	return []

## What does not fit, as [list, index, text, where]. The game leaves these out rather than break.
static func problems(g: RoadGraph) -> Array:
	var out := []
	var tar := CollisionGrid.new() # the carriageways and the railway
	for e in g.edges:
		tar.add((e.pa + e.pb) * 0.5, e.dir, Vector2(e.length * 0.5, e.half - 0.6), e.id)
	for line: PackedVector2Array in [Train.LINE, Train.branch()]:
		for i in line.size() - 1:
			var d := line[i + 1] - line[i]
			tar.add((line[i] + line[i + 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5, 2.2 if line == Train.LINE else 3.6), -1)
	for e in g.streets:
		var x = Geometry2D.segment_intersects_segment(e.pa, e.pb, Vector2(Train.LINE[-1].x, -716.0), Vector2(Train.LINE[-1].x, Train.DOWN))
		if x != null: # there it lies on a bank
			for i in ROADS.size():
				if ROADS[i][0] == e.name:
					out.append(["roads", i, "%s runs into the railway bank" % e.name, x])
					break
	for x in g.islands:
		out.append(["roads", x[0], "%s is not joined to the rest" % ROADS[x[0]][0], x[1]])
	out.append_array(g.unbuilt)
	for i in BRIDGES.size():
		if g.spans.has(i):
			var low := too_low(g, g.spans[i])
			if not low.is_empty():
				out.append(["bridges", i, low[0], low[1]])
	var why := airport_trouble()
	if not why.is_empty():
		out.append(["airport", 0, why[0], why[1]])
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
		if l.size() > 5:
			var shore := lake_shape(l)
			if not Lands.sound(shore):
				out.append(["lakes", i, "The lake's shore crosses itself", c])
				continue
			for e in g.streets:
				var p := _wet(shore, e.pa, e.pb, e.half + 0.4)
				if p.is_finite():
					out.append(["lakes", i, "%s runs into the water" % e.name, p])
					break
			continue
		var r := Vector2(l[2], l[3])
		for e in g.streets:
			var swell := r + Vector2.ONE * (e.half + 0.4)
			var p := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, (e.pa - c) / swell, (e.pb - c) / swell)
			if p.length() < 1.0:
				out.append(["lakes", i, "%s runs into the water" % e.name, c + p * swell])
				break
	return out
