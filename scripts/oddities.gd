class_name Oddities
## The paper's corner for strange news. All of it was in real newspapers, told here in our own words.
## Read in, among others, VnExpress, Tuổi Trẻ News, NPR, CBS News, the Irish Times, Smithsonian and Wikipedia.

const STORIES := [
	"Eight buffaloes trotted over Đà Nẵng's Dragon Bridge in the morning rush of March 2026. None wore a helmet.",
	"A man in Sài Gòn opened the box of his motorbike in 2022 and found a two-metre python in it. It had not paid the fare.",
	"A wild boar ran off with a sunbather's laptop bag at a lake in Berlin. He chased it and won, without a stitch on.",
	"A railway near Tokyo said it was deeply sorry: one of its trains had left 20 seconds early. Nobody had missed it.",
	"Norway's royal guard has a major general who eats fish and lives in Edinburgh Zoo. Sir Nils Olav is a penguin.",
	"The Swedish town of Gävle builds a giant straw goat every Christmas. It has been burnt or wrecked some 40 times.",
	"Asked to name a polar ship, the British public chose Boaty McBoatface. The minister said no. A small submarine got the name.",
	"Rocco, a parrot in England, asked the smart speaker for watermelon, ice cream and a kettle. A child lock saved the bill.",
	"Inky the octopus left his tank in New Zealand one night, crossed the floor and took a drainpipe to the sea. No note was found.",
	"In 1932 Australia sent soldiers with machine guns against the emus eating its wheat. The emus won.",
	"First home in the 1904 Olympic marathon had come part of the way by car. The man in fourth had stopped for a nap.",
	"For twenty years the honorary mayor of Talkeetna, Alaska, was a cat called Stubbs. His office was the village shop.",
	"A bank in Italy takes Parmesan as security for loans. Hundreds of thousands of cheeses lie ripening in its vaults.",
	"In Finland husbands race with their wives on their backs. The winner gets her weight in beer.",
	"A zoo in China had no pandas, so in 2024 it showed two fluffy dogs dyed black and white. Visitors were not fooled for long.",
	"A raccoon broke into a shop in Virginia, tried the spirits and was found asleep in the toilet. It went home sober.",
	"Shrek the sheep hid from the shearers in New Zealand caves for six years. His wool was enough for twenty suits.",
	"A Belgian farmer moved a stone that was in his tractor's way. It marked the border: France had lost two metres.",
]

## One a day, and none again before all have been in.
static func of(day: int) -> String:
	var n := STORIES.size()
	return STORIES[posmod(day * 7, n)]
