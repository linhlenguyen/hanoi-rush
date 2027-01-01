class_name Facts
## The paper's corner of fun facts about Hanoi and Vietnam, each one looked up and told in our own words.
## Read in, among others, VnExpress, VietnamNet, Tuổi Trẻ News, Hanoi Times, Atlas Obscura and Wikipedia.

const ALL := [
	"Hanoi became the capital in 1010. Its name then was Thăng Long, the ascending dragon.",
	"Hà Nội means \"inside the rivers\". Emperor Minh Mạng gave the city that name in 1831.",
	"A Hanoi barman is said to have whipped up the first egg coffee in 1946, when milk was hard to find.",
	"In 1902 Hanoi paid for every rat tail handed in. Soon rats without tails ran about, set free to breed more.",
	"Long Biên bridge was built from 1899 to 1902. Trains, motorbikes, bicycles and walkers still share it.",
	"The ceramic mural along Hanoi's dyke is nearly 4 km long. It won a Guinness world record in 2010.",
	"Hồ Khanh found Sơn Đoòng, the world's biggest cave, while sheltering from a storm. Then he lost it for years.",
	"Vietnam sells more cashew nuts and more pepper abroad than any other country.",
	"No country grows more robusta than Vietnam. It is the strong, bitter bean in your cà phê.",
	"Hoàn Kiếm lake's famous turtle weighed about 170 kg. It now rests in a glass case at Ngọc Sơn temple.",
	"Vietnam has about 77 million motorbikes. That is 77 for every 100 people, babies included.",
	"82 stone turtles carry scholars' names at the Temple of Literature. Students rubbed their heads for luck.",
	"It takes about 1,000 lotus flowers to scent one kilo of West Lake's lotus tea.",
	"At least three in ten Vietnamese have the family name Nguyễn.",
	"Science only learned of the saola in 1992, from a skull in a hunter's home. It is called the Asian unicorn.",
	"Water puppets go back about 1,000 years. They are thought to have begun in flooded rice fields.",
	"Hàng means goods. Hàng Đồng was the street for copper, and Hàng Tre the one for bamboo.",
	"An emperor dreamed of a goddess on a lotus. In 1049 he built the One Pillar Pagoda to look like it.",
	"Fansipan is the highest mountain in Indochina. Measured again, it came out 4 m taller: 3,147 m.",
	"A week before Tết, families set carp free in the lakes. The Kitchen Gods ride them up to heaven.",
	"Đà Nẵng's Dragon Bridge is 666 m long. On weekend nights it breathes fire, then water.",
	"Say \"ma\" in six tones and you get a ghost, a mother, a grave, a horse, a rice seedling and \"but\".",
]

## One a day, and none again before all have been in.
## Shuffled anew for every career, `luck`; none comes back before all have been told.
static func of(day: int, luck := 0) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("facts%d" % luck)
	var order := range(ALL.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var was: int = order[i]
		order[i] = order[j]
		order[j] = was
	return ALL[order[posmod(day, order.size())]]
