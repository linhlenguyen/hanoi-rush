class_name Glyphs
## Tiny pictograms for shops, weather and money, drawn as text so they need no
## files. One letter per pixel, see PAL. Used on shop signs, maps and the HUD.

const PAL := {"K": "23262e", "W": "f6f3ea", "w": "c3cad4", "g": "8a8f9c", "R": "d8432e", "r": "8f2a22", "O": "f08a3c", "Y": "ffd35c", "y": "c08a24",
	"G": "3fb062", "d": "23703f", "B": "4a8fd8", "b": "274f8a", "C": "8fd8ee", "N": "8a5a34", "n": "cf9d62", "s": "f5c890", "P": "f08ab0", "V": "9a6fc0"}

const ART := {
	# the three bars by the speed, in one colour
	"fuel_bar": ["KKKKK....", "K...K.K..", "K...K..K.", "KKKKK..KK", "KKKKKK..K", "KKKKK.K.K", "KKKKK.K.K", "KKKKK..K.", "KKKKKK..."],
	"volt_bar": ["....KKK..", "...KKK...", "..KKK....", ".KKKKKK..", "...KKK...", "..KKK....", ".KKK.....", ".KK......", "K........"], # an electric one runs on this
	"bike_bar": [".....KKK...", ".......K...", "KKKKK..KK..", ".KKKKKKKK..", "..KKKKKK.K.", ".KK.KKK.KK.", "K..K...K..K", "K..K...K..K", ".KK.....KK."],
	"stamina_bar": [".........", ".KK...KK.", "KKKK.KKKK", "K.KKKKKKK", "K.KKKKKKK", ".KKKKKKK.", "..KKKKK..", "...KKK...", "....K...."],
	# the buttons for thumbs
	"horn": [".......YY..", "......YYY.W", ".RR..YYYY..", "RRRRyYYYY..", "RRRRyYYYYWW", "RRRRyYYYY..", ".RR..YYYY..", "......YYY.W", ".......YY.."],
	"camera": [".WW..WW....", "WggWWggW...", "WggWWggW...", ".WW..WW...W", "WWWWWWWW.WW", "WRWWWWWWWWW", "WWWWWWWWWWW", "WWWWWWWW.WW", "wwwwwwww..w"],
	"map": ["WWW.....WWW", "WGGWWWRRRGW", "WGGwGWRWRGW", "WGYwGWRRRGW", "WGYwGWGRGGW", "WGGYYYYRGGW", "WGGwGGGwGGW", "WWWwGGGwWWW", "...WWWWW..."],
	"bell": ["....Y....", "...YYY...", "..YYYYY..", "..YYYYY..", "..YYYYY..", "..YYYYY..", ".YYYYYYY.", "YYYYYYYYY", "....y...."],
	"way": ["....W....", "...WWW...", "...WWW...", "..WWWWW..", "..WWWWW..", ".WWWWWWW.", ".WWW.WWW.", "WWW...WWW", "W.......W"],
	"way_off": ["R...w....", "RR.www...", ".RRwww...", "..RRwww..", "..wRRww..", ".wwwRRww.", ".www.RRw.", "www...RRw", "w......RR"],
	"bell_off": ["R...w....", "RR.www...", ".RRwwww..", "..RRwww..", "..wRRww..", "..wwRRw..", ".wwwwRRw.", "wwwwwwRRw", "....g..RR"],
	"pause": [".WWW.WWW.", ".WWW.WWW.", ".WWW.WWW.", ".WWW.WWW.", ".WWW.WWW.", ".WWW.WWW.", ".WWW.WWW.", ".WWW.WWW.", ".www.www."],
	# temples, and what praying is good for
	"pagoda": ["....Y....", "...YRY...", "Y.YRRRY.Y", ".RRRRRRR.", "..WNWNW..", "Y.RRRRR.Y", "RRRRRRRRR", ".WNWNWNW.", ".WNWNWNW."],
	"heart": [".........", ".RR...RR.", "RPRR.RRRR", "RPRRRRRRR", "RRRRRRRRR", ".RRRRRRR.", "..RRRRR..", "...RRR...", "....R...."],
	"shield": ["....B....", ".BBBWBBB.", ".BCCWBBB.", ".BCCWBBB.", ".WWWWWWW.", ".BBBWBBB.", "..BBWBB..", "...BWB...", "....B...."],
	"clock": ["..ggggg..", ".gWWWWWg.", "gWWWKWWWg", "gWWWKWWWg", "gWWWKKKWg", "gWWWWWWWg", "gWWWWWWWg", ".gWWWWWg.", "..ggggg.."],
	"dizzy": [".VVVVVV..", "V......V.", "V..VVV..V", "V.V...V.V", "V.V.V.V.V", "V.V..VV.V", "V..V....V", ".V..VVVV.", "..VV....."], # too much coffee
	# food and drink
	"bowl": ["..w..w...", "...w..w..", "..w..w...", ".........", "YnYRYGYnY", "RRRRRRRRR", ".RWRWRWR.", "..RRRRR..", "...RRR..."],
	"cup": ["..g.g....", "...g.g...", ".........", "BBBBBBB..", "BNNNNNBBB", "BBBBBBB.B", "BBBBBBBBB", ".BBBBB...", "bbbbbbbbb"],
	"glass": ["BBBBBBBB.", "BnCnnCnB.", "BnnCnnnB.", "BnCnnCnB.", ".BnnnnB..", ".BnCnnB..", ".BnnnnB..", ".BBBBBB..", "........."],
	"milktea": ["......R..", ".....R...", ".VVVVVVV.", "..nnnnn..", "..nnnnn..", "..nnnnn..", "..KnKnK..", "..nKnKn..", "..nnnnn.."],
	"beer": [".wwwww...", "wwwwwww..", "yYYwYYww.", "yYYYYYy.y", "yYyYyYy.y", "yYyYyYy.y", "yYyYyYyy.", "yYYYYYy..", "yyyyyyy.."],
	"bread": [".........", ".....yyy.", "...yyYyyN", "..yyYyyyN", ".yGRGyyN.", "yGRGyyN..", "yyyyyN...", ".NNNN....", "........."],
	"grill": [".........", "gNNrNNrNg", ".........", "grNNrNNrg", ".........", ".R.O.R.O.", "KKKKKKKKK", ".K.....K.", ".K.....K."],
	"buncha": [".........", ".WW..NN..", "WWWWNrrN.", "WwWWNNrNG", "WWwNNNNGG", "BBBBBBBBB", "BWBWBWBWB", ".BBBBBBB.", "..BBBBB.."], # noodles, grilled patties and herbs
	"steamer": ["..g..g...", "...g..g..", "nnnnnnnnn", "NnNnNnNnN", "nnnnnnnnn", "NnNnNnNnN", "nnnnnnnnn", "ggggggggg", ".ggggggg."],
	"fish": [".........", ".........", "..BBB...B", ".BBBBB.BB", "BKBbBBBB.", "BBBbBBBB.", ".BBBBB.BB", "..BBB...B", "........."],
	"shrimp": ["..OOOO...", ".OKOOOO..", ".OO..OOO.", "......OO.", ".....OOO.", "..OOOOO..", ".OO.OO...", "O.O......", "........."],
	"snail": [".........", "..VVVV...", ".VPPPPV..", "VPPVVPPV.", "VPVPPVPVn", "VPVVPPPVn", ".VPPPPVnn", "nnnnnnnn.", "........."],
	"icecream": ["...PPP...", "..PPWPP..", ".PPPPPPP.", ".PPPPPPP.", "..nNnNn..", "..NnNnN..", "...nNn...", "...NnN...", "....n...."],
	"wine": ["...dd....", "...dd....", "...dd....", "..dddd...", "..dYYd...", "..dYYd...", "..dddd...", "..dddd...", "..dddd..."],
	"fruit": ["....NGG..", "....NG...", ".OOOOOO..", "OOYOOOOO.", "OYOOOOOO.", "OOOOOOOO.", "OOOOOOOO.", ".OOOOOO..", "........."],
	# other trades
	"basket": ["..NNNNN..", ".N.....N.", ".N.....N.", "RRRRRRRRR", "RYRYRYRYR", "RYRYRYRYR", ".RYRYRYR.", ".RRRRRRR.", "........."],
	# a spanner across a screwdriver: steel for a garage, orange for someone at the kerb
	"wrench": ["..g....RR..", "..gg..RRr..", "g..g.RRr...", "ggggg.r....", ".gggKK.....", "....KgK....", "...K.KgK...", "..KK..KgK..", ".KK....KgK.", "KK......KK.", "..........."],
	"patch": ["..O....NN..", "..OO..NNN..", "O..O.NNN...", "OOOOO.N....", ".OOOyy.....", "....yyy....", "...w.yyy...", "..ww..yyy..", ".ww....yyy.", "ww......yy.", "..........."],
	"scissors": ["g.......g", ".g.....g.", "..g...g..", "...g.g...", "....g....", "..RR.RR..", ".R..R..R.", ".R..R..R.", "..RR.RR.."],
	"cross": ["...GGG...", "...GGG...", "...GGG...", "GGGGGGGGG", "GGGGGGGGG", "GGGGGGGGG", "...GGG...", "...GGG...", "...GGG..."],
	# kinds of rides
	"plane": ["....W....", "....W....", "...WWW...", "..WWWWW..", "BBBBBBBBB", "B..WWW..B", "...WWW...", "..RRRRR..", "....R...."],
	"train": [".RRRRRRR.", "RRRRRRRRR", "RCCCRCCCR", "RCCCRCCCR", "RRRRRRRRR", "RYRRRRRYR", "rrrrrrrrr", ".gg...gg.", "ggggggggg"],
	"village": ["....Y....", "...YYY...", "..YYYYY..", ".YYYYYYY.", "yyyyyyyyy", "..n...n..", "G.n.N.n.G", "GGnNNNnGG", "ddddddddd"],
	"photo": [".........", "...gggg..", ".WWWWWWW.", "WWWKKKWRW", "WWKCCKKWW", "WWKCBCKWW", "WWKKCKKWW", ".WWKKKWW.", "........."],
	"peak": [".........", "....W....", "...WWW...", "...WnW.W.", "..nnnnWWW", "..nnnnnWn", ".nnnnnnnn", ".GGnnGGnn", "GGGGGGGGG"],
	"leaf": [".....GGG.", "...GGGGG.", "..GGGdGG.", ".GGGdGGG.", ".GGdGGG..", ".GdGGG...", ".dGG.....", "d........", "........."],
	"tooth": [".ww...ww.", "wwwwwwwww", "wwwwwwwww", "wwwwwwwww", ".wwwwwww.", ".www.www.", ".ww...ww.", ".ww...ww.", "..w...w.."],
	"bed": [".........", "N........", "Nww......", "NwwBBBBBN", "NBBBBBBBN", "NBBBBBBBN", "NNNNNNNNN", "N.......N", "........."],
	"shirt": [".BB...BB.", "BBBBBBBBB", "BBBBBBBBB", "B.BBBBB.B", "..BBBBB..", "..BBBBB..", "..BBBBB..", "..BBBBB..", "........."],
	"shoe": [".........", ".........", "NN.......", "NNNN.....", "NNNwN....", "NNNNwNN..", "NNNNNNNNN", "ggggggggg", "........."],
	"ring": ["...CBC...", "...BCB...", "....B....", "..YYYYY..", ".YY...YY.", ".Y.....Y.", ".YY...YY.", "..YYYYY..", "........."],
	"phone": ["..KKKKK..", "..KBBBK..", "..KBCBK..", "..KBBBK..", "..KCBBK..", "..KBBBK..", "..KKKKK..", "..KKwKK..", "..KKKKK.."],
	"laptop": [".........", ".KKKKKKK.", ".KCCCCCK.", ".KCBBBCK.", ".KCCCCCK.", ".KKKKKKK.", "ggggggggg", "ggggggggg", "........."],
	"flower": ["..PP.PP..", "..PPYPP..", "...YYY...", "..PPYPP..", "..PP.PP..", "....G....", ".GG.G....", "..GGG.GG.", "....GGG.."],
	"book": [".........", "bWWWbWWWb", "bWgWbWgWb", "bWWWbWWWb", "bWgWbWgWb", "bWWWbWWWb", "bWWWbWWWb", "bbbbbbbbb", "........."],
	"mic": ["...ggg...", "..gwgwg..", "..ggwgg..", "..gwgwg..", "...ggg...", "...KKK...", "...KKK...", "....K....", "....K...."],
	"printer": ["..wwwww..", "..wwwww..", "KKKKKKKKK", "KgKKKKGRK", "KKKKKKKKK", "K.wwwww.K", "..wgggw..", "..wwwww..", "........."],
	"chair": [".N.......", ".N.......", ".N.......", ".N.......", ".NNNNNN..", ".NNNNNN..", ".N....N..", ".N....N..", ".N....N.."],
	"thread": ["NNNNNNN..", ".RRRRR...", ".PRPRP...", ".RRRRR..g", ".PRPRP..g", ".RRRRR..g", "NNNNNNN.g", "........g", "........."],
	"bicycle": [".........", "RR...gg..", ".R....g..", ".RRRRRR..", ".gRR.Rgg.", "g.RgRg..g", "g..g.g..g", ".gg...gg.", "........."],
	"vase": ["..BBBBB..", "...www...", "..wBwBw..", ".wBwBwBw.", ".BwBwBwB.", ".wBwBwBw.", "..wwwww..", "...www...", "..BBBBB.."],
	"picture": ["yyyyyyyyy", "yCCCCCYCy", "yCCCCCCCy", "yCCGCCCCy", "yCGGGCGCy", "yGGGGGGGy", "yyyyyyyyy", ".........", "........."],
	"box": ["nnnnYnnnn", "nnnnYnnnn", "nnnnYnnnn", "NNNNyNNNN", "nnnnYnnnn", "nnnnYnnnn", "nnnnYnnnn", "nnnnYnnnn", "NNNNyNNNN"],
	"depot": ["....b....", "..bbbbb..", "bbbbbbbbb", "g.......g", "g.nnYnn.g", "g.nnYnn.g", "g.NNyNN.g", "g.nnYnn.g", "g.nnYnn.g"], # a parcel under a roof
	"jerry": ["..KKK..R.", "..K.K.RR.", ".RRRRRR..", "RRRRRRRR.", "RYRRRYRR.", "RRYRYRRR.", "RRRYRRRR.", "RRYRYRRR.", "RRRRRRRR."],
	"typhoon": ["....wwwww....", "..wwwwwwwww..", ".www.....www.", ".ww..www..ww.", ".....wwww.ww.", "..w.wwKww.ww.", ".ww.wwwww.w..", ".ww..www.....", ".ww.......ww.", ".www.....www.", "..wwwwwwwww..", "B...wwwww..B.", "..B...B...B.."],
	"super": ["....RRRRR....", "..RRRRRRRRR..", ".RRR.....RRR.", ".RR..RRR..RR.", ".....RRRR.RR.", "..R.RRKRR.RR.", ".RR.RRRRR.R..", ".RR..RRR.....", ".RR.......RR.", ".RRR.....RRR.", "..RRRRRRRRR..", "B...RRRRR..B.", "..B...B...B.."],
	"pump": [".RRRRR.K.", ".RwwwR..K", ".RwwwR..K", ".RRRRR.KK", ".RRRRRKK.", ".RRRRR.K.", ".RRRRR.K.", ".RRRRRKK.", "KKKKKKK.."],
	"police": ["BBBBBBBBB", "BWWWWWWWB", "BWBBYBBWB", "BWYYYYYWB", "BWBYYYBWB", "BWBYBYBWB", ".BWBBBWB.", "..BWWWB..", "...BBB..."],
	"police_hot": ["RRRRRRRRR", "RWWWWWWWR", "RWRRYRRWR", "RWYYYYYWR", "RWRYYYRWR", "RWRYRYRWR", ".RWRRRWR.", "..RWWWR..", "...RRR..."],
	"gear": ["...www...", ".w.www.w.", "..wwwww..", "www...www", "www...www", "www...www", "..wwwww..", ".w.www.w.", "...www..."],
	"keys": [".........", "wwwwwwwww", "wKwKwKwKw", "wwwwwwwww", "wwKwKwKww", "wwwwwwwww", "wwKKKKKww", "wwwwwwwww", "........."],
	"speaker": ["....W....", "...WW..C.", "WWWWW.C.C", "WWWWW..CC", "WWWWW..CC", "WWWWW..CC", "WWWWW.C.C", "...WW..C.", "....W...."],
	"silent": ["....w....", "...ww....", "wwwww.R.R", "wwwww.R.R", "wwwww..R.", "wwwww.R.R", "wwwww.R.R", "...ww....", "....w...."],
	"house": ["....w....", "...www...", "..wwwww..", ".wwwwwww.", "wwwwwwwww", ".wwwwwww.", ".ww...ww.", ".ww...ww.", ".ww...ww."],
	"dumbbell": [".........", ".K.....K.", "KK.....KK", "KK.....KK", "KKgggggKK", "KK.....KK", "KK.....KK", ".K.....K.", "........."],
	"bank": ["....d....", "..ddYdd..", ".ddYYYdd.", "ddddddddd", ".G.G.G.G.", ".G.G.G.G.", ".G.G.G.G.", "ddddddddd", "ddddddddd"],
	"office": [".........", "..KKKKK..", "..K...K..", "NNNNNNNNN", "NnnnnnnnN", "NnnnYnnnN", "NNNNYNNNN", "NnnnnnnnN", "NNNNNNNNN"],
	"door": ["NNNNNN...", "NnnnnN...", "NnnnnN.Y.", "NnnnnN.YY", "NnnYnYYYY", "NnnnnN.YY", "NnnnnN.Y.", "NnnnnN...", "NNNNNN..."],
	"radio": ["......g..", ".....g...", "....g....", "NNNNNNNNN", "NKKKNYYYN", "NKgKNNNNN", "NKKKNRNRN", "NNNNNNNNN", "........."],
	# people on the road, and days to remember
	"person": ["...KKK...", "..KnnnK..", "...nnn...", "..CCCCC..", ".CCCCCCC.", ".CCCCCCC.", ".n.CCC.n.", "...K.K...", "...K.K..."],
	"mark": ["..K......", "..KRRRR..", "..KRRRRRR", "..KRRRRR.", "..KRRR...", "..K......", "..K......", "..K......", ".KKK....."],   # a spot of your own choosing
	"face": ["..NNNNN..", ".NNNNNNN.", "NNsssssNN", "NsssssssN", "NsKsssKsN", ".sssssss.", ".sRsssRs.", "..sRRRs..", "...sss..."], # someone who wants a ride
	"spanner": [".....gg..", "....gg..g", "....gg.gg", "....ggggg", "...RRggg.", "..RRR....", ".RRR.....", "RRR......", "RR......."],
	"help": [".........", "....R....", "...RRR...", "...RWR...", "..RRWRR..", "..RRWRR..", ".RRRRRRR.", ".RRRWRRR.", "RRRRRRRRR"],
	"drip": ["....C....", "....C....", "...CCC...", "...CBC...", "..CBBBC..", ".CBBBBBC.", ".CWBBBBC.", ".CBWBBBC.", "..CCCCC.."],
	"therm": ["...www...", "...wKw...", "...wRw...", "...wRw...", "...wRw...", "..wwRww..", "..wRRRw..", "..wRRRw..", "...www..."],
	"dust": [".........", "..www....", ".wwwww...", "wwwwwwww.", ".........", ".nnnnnnnn", "nnnnnnn..", ".........", "..g.g.g.."],
	"lean": ["......YY.", "......YY.", "....OOO..", "...OOO...", "..wwwOO..", ".wKw.www.", ".www.wKw.", ".....www.", "WWWWWWWWW"],
	"soak": ["..C......", ".CCC.....", ".CwC..C..", ".CCC.CCC.", "..C..CwC.", "....CCCC.", "..C...C..", ".CCC.....", ".CCC....."],
	"mask": [".........", ".........", "..CCCCC..", "wCCCCCCCw", "wCwwwwwCw", "wCCCCCCCw", "wCwwwwwCw", "..CCCCC..", "........."],
	"mate": [".........", ".RR...RR.", "RRRR.RRRR", "RRRRRRRRR", "RRRRRRRRR", ".RRRRRRR.", "..RRRRR..", "...RRR...", "....R...."],
	"ball": ["..WWWWW..", ".WWKKKWW.", "WWWKKKWWW", "KWWWKWWWK", "KKWWWWWKK", "KWWWWWWWK", "WWKKWKKWW", ".WKKWKKW.", "..WWWWW.."],
	"lantern": ["....K....", "..YYYYY..", ".RRRRRRR.", "RRYRYRYRR", "RRYRYRYRR", "RRYRYRYRR", ".RRRRRRR.", "..YYYYY..", "....Y...."],
	"peach": ["..PP.PP..", ".PPPPPPP.", ".PPYPPYP.", "PPPNPNPPP", ".P.NNN.P.", "....N....", "....N....", "..rrrrr..", "...rrr..."],
	# money, rating, clock
	"coin": ["..yyyyy..", ".yYYYYYy.", "yYYYYYYYy", "yYYyyyYYy", "yYYy.yYYy", "yYYyyyYYy", "yYYYYYYYy", ".yYYYYYy.", "..yyyyy.."],
	"fallen": [".........", ".GGG.....", "GGdGG....", "GdGGGG..N", "GGGGNNNNN", "GGdGGG..N", "GdGGG....", ".GGG.....", "........."], # a tree that lies there
	"works": [".........", "OOWWOOWWO", "OWWOOWWOO", ".g.....g.", "OOWWOOWWO", "OWWOOWWOO", ".g.....g.", ".g.....g.", "ggg...ggg"], # roadworks
	"sale": ["RRRRRRRRR", "RWWRRRWRR", "RWWRRWWRR", "RRRRWWRRR", "RRRWWRRRR", "RRWWRRRRR", "RRWRRRWWR", "RRRRRRWWR", "RRRRRRRRR"], # cheap today
	"fragile": [".RRRRRRR.", ".RWWRWWR.", ".RWRRWWR.", ".RWWRWWR.", "..RWWWR..", "...RRR...", "....R....", "....R....", "..RRRRR.."],
	"star": ["....Y....", "....Y....", "...YYY...", "YYYYYYYYY", ".YYYYYYY.", "..YYYYY..", "..YYYYY..", ".YY...YY.", ".Y.....Y."],
	# weather, 13 wide
	"sunny": ["......Y......", "..Y...Y...Y..", "...Y.....Y...", ".....YYY.....", "....YYYYY....", "...YYYYYYY...", "YY.YYYYYYY.YY", "...YYYYYYY...", "....YYYYY....", ".....YYY.....", "...Y.....Y...", "..Y...Y...Y..", "......Y......"],
	"moon": [".....YYYY....", "...YYYY......", "..YYYY.......", "..YYY........", ".YYYY........", ".YYYY........", ".YYYY........", ".YYYYY.......", "..YYYYY....Y.", "..YYYYYYYYYY.", "...YYYYYYYY..", ".....YYYY....", "............."],
	"cloudy": [".............", ".......YYY...", "......YYYYY..", "....WWWWYYY..", "...WWWWWWYY..", ".WWWWWWWWWW..", "WWWWWWWWWWWW.", "WWWWWWWWWWWWW", ".wwwwwwwwwww.", ".............", ".............", ".............", "............."],
	"fog": [".............", "....WWWW.....", "..WWWWWWWW...", ".............", "WWWWWWWWWWW..", ".............", "..wwwwwwwwwww", ".............", "wwwwwwwwwww..", ".............", "...wwwwwww...", ".............", "............."],
	"heat": ["......O......", "..O...O...O..", "...O.....O...", ".....RRR.....", "....ROOOR....", "...ROOYOOR...", "OO.ROYYYOR.OO", "...ROOYOOR...", "....ROOOR....", ".....RRR.....", ".............", ".RR..RR..RR..", "...RR..RR..RR"],
	"smog": ["....nnnn.....", "...nnnnnnn...", ".nnnnnnnnnn..", "nnnnnnnnnnnn.", ".NNNNNNNNNN..", ".............", "..NNNNNNNNNN.", ".............", "NNNNNNNNN....", ".............", "...g..g...g..", ".g...g..g....", "............."],
	"drizzle": ["....WWWW.....", "...WWWWWW....", ".WWWWWWWWWW..", "WWWWWWWWWWWW.", "WWWWWWWWWWWWW", ".wwwwwwwwwww.", ".............", "...B.....B...", "...B.....B...", ".............", "......B......", "......B......", "............."],
	"rain": ["....wwww.....", "...wwwwww....", ".wwwwwwwwww..", "wwwwwwwwwwww.", "wwwwwwwwwwwww", ".ggggggggggg.", ".............", "..B..B..B..B.", ".B..B..B..B..", ".............", "...B..B..B...", "..B..B..B....", "............."],
	"storm": ["....gggg.....", "...gggggg....", ".gggggggggg..", "gggggggggggg.", "ggggggggggggg", ".ggggggggggg.", ".............", "....B..B..B..", "...B..B..B...", "WWWWWWWWW....", ".........W...", "WWWWWW..W....", "............."],
	"thunder": ["....gggg.....", "...gggggg....", ".gggggggggg..", "gggggggggggg.", "ggggggggggggg", ".ggYYgggYYgg.", "..YY...YY....", ".YYYY..YYY...", "...YY....YY..", "..YY....YY...", "..Y.....Y....", ".............", "............."],
}

## What a sign says -> what is sold there. The first match wins.
const TRADES := [["PHỞ", "bowl"], ["BÚN CHẢ", "buncha"], ["BÚN", "bowl"], ["CƠM", "bowl"], ["CHÁO", "bowl"], ["CÀ PHÊ", "cup"], ["NÂU ĐÁ", "cup"], ["BIA", "beer"], ["RƯỢU", "wine"],
	["TRÀ SỮA", "milktea"], ["NƯỚC MÍA", "milktea"], ["TRÀ", "glass"], ["BÁNH MÌ", "bread"], ["BÁNH CUỐN", "steamer"], ["XÔI", "steamer"], ["CHÈ", "icecream"], ["KEM", "icecream"],
	["CHẢ CÁ", "fish"], ["BÁNH TÔM", "shrimp"], ["ỐC", "snail"], ["LẨU", "grill"], ["NEM", "grill"], ["TẠP HÓA", "basket"], ["SỬA XE", "wrench"], ["VÁ XĂM", "wrench"], ["BƠM VÁ", "wrench"], ["CẮT TÓC", "scissors"],
	["NHÀ THUỐC", "cross"], ["THUỐC NAM", "leaf"], ["NHA KHOA", "tooth"], ["KHÁCH SẠN", "bed"], ["QUẦN ÁO", "shirt"], ["GIẶT", "shirt"], ["GIÀY", "shoe"], ["VÀNG", "ring"],
	["ĐIỆN THOẠI", "phone"], ["LAPTOP", "laptop"], ["NET", "laptop"], ["VĂN PHÒNG", "book"], ["SÁCH", "book"], ["HOA", "flower"], ["KARAOKE", "mic"], ["PHOTOCOPY", "printer"],
	["ĐỒ GỖ", "chair"], ["MAY", "thread"], ["XE ĐẠP", "bicycle"], ["GỐM", "vase"], ["TRANH", "picture"], ["KHO ", "box"], ["XĂNG", "pump"], ["CHỢ", "basket"], ["NGÂN HÀNG", "bank"], ["GA ", ""]]
## Sellers you can order from, and the places that keep a rider going.
const STALL := {"pho": "bowl", "banh_mi_stand": "bread", "banh_mi": "bread", "alley_banh_mi": "bread", "cafe": "cup", "alley_cafe": "cup", "alley_food": "buncha", "tra_da": "glass", "sua_xe": "patch", "xang_le": "jerry"}
const PLACE := {"warehouse": "depot", "garage": "wrench", "fuel": "pump", "fare": "face", "stuck_fuel": "jerry", "stuck_tool": "spanner", "mark": "mark", "home": "house", "office": "office", "gym": "dumbbell", "temple": "pagoda", "gear": "shirt", "tech": "phone", "bank": "bank"}

const LARGE := {"wrench": 1, "patch": 1}   ## pixels these stick out on each side of the 9 the others have
static var _made := {}

static func tex(id: String) -> ImageTexture:
	if not _made.has(id) and Faces.is_face(id):
		if _made.size() > 600: # nobody stays for ever
			for k in _made.keys().filter(Faces.is_face):
				_made.erase(k)
				_shapes.erase(k)
		_made[id] = ImageTexture.create_from_image(Faces.draw(id))
	if not _made.has(id):
		var rows: Array = ART[id]
		var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var c: String = rows[y][x]
				if c != ".":
					img.set_pixel(x, y, Color(PAL[c]))
		_made[id] = ImageTexture.create_from_image(img)
	return _made[id]

## Pixels it sticks out on each side of the 9 the others have.
static func _past(id: String) -> int:
	return 1 if Faces.is_face(id) and id.count("|") == 7 else LARGE.get(id, 0)

static func trade(sign_text: String) -> String:
	var t := sign_text.to_upper()
	if t.begins_with("#") or t.begins_with("!"):
		return ""
	for p in TRADES:
		if t.trim_prefix("@").begins_with(p[0]):
			return p[1]
	return ""

static func sky(kind: String, minute: float) -> String:
	return "moon" if kind == "sunny" and (minute > 1110.0 or minute < 330.0) else kind

## The same with a thin outline and nothing behind it, to stand on its own over streets and maps.
static func bare(ci: CanvasItem, id: String, p: Vector2, line := Color(0, 0, 0, 0.75)) -> void:
	var t := tex(id)
	p -= Vector2.ONE * float(_past(id))
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		ci.draw_texture_rect(shape(id), Rect2(p.floor() + d, t.get_size()), false, line)
	ci.draw_texture_rect(t, Rect2(p.floor(), t.get_size()), false)

## Its outline filled with white, to be tinted.
static var _shapes := {}
static func shape(id: String) -> ImageTexture:
	if not _shapes.has(id):
		var img := tex(id).get_image()
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		_shapes[id] = ImageTexture.create_from_image(img)
	return _shapes[id]

## Draws one at a whole number of times its size.
static func put(ci: CanvasItem, id: String, p: Vector2, times := 1) -> void:
	var t := tex(id)
	p -= Vector2.ONE * float(_past(id) * times)
	ci.draw_texture_rect(t, Rect2(p.floor(), t.get_size() * times), false)
