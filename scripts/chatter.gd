class_name Chatter
## What passengers say on the way: whatever comes into their heads. Nobody answers.
## {to} is where they are going, {here} the street you are on. Lists are picked
## by what is happening, see pick().

const TALK := {
	"tail": [
		"Nó bảo hôm nay đi làm cơ mà... làm gì ở đây?",
		"Mình xem phim trinh thám nhiều lắm, yên tâm.",
		"Cứ tự nhiên như không nhé.",
		"Nó mà quay lại thì mình cúi xuống.",
		"Hồi hộp quá, tay mình run hết cả rồi.",
		"Đừng bấm còi nhé!",
	],
	"flee": [
		"Tôi nợ nó có hai trăm nghìn thôi mà!",
		"Vào ngõ nào nhỏ nhỏ ấy!",
		"Đừng hỏi, cứ chạy đi!",
		"Nó khỏe lắm đấy, đừng để nó tóm được!",
		"Biết thế hôm nay ở nhà cho lành.",
	],
	"any": [
		"Hà Nội lắm ngõ thật, trong ngõ lại có ngách.",
		"Nhà mình có con mèo tên Phở, mà chỉ ăn bún.",
		"Mẹ mình bảo đi bộ cho khỏe, mà mình lười.",
		"Mình vừa xin nghỉ việc đấy. Sếp chưa biết đâu.",
		"Mình đi xem mắt đây, lần thứ mười hai rồi.",
		"Đường {here} hồi xưa vắng lắm.",
		"Alo? Ừ, đang trên xe rồi! Năm phút nữa nhé!",
		"Alo mẹ à? Dạ, con ăn rồi, con mặc ấm rồi.",
		"Dạ mẹ... con hai tám tuổi rồi mẹ.",
		"Ơ, mình khóa cửa chưa nhỉ?",
		"Thôi chết, hình như quên tắt bếp...",
		"Cái cây kia chắc phải trăm tuổi rồi.",
		"Dây điện chằng chịt thế kia mà vẫn có điện.",
		"Ghế nhựa thấp thế kia mà ngồi vẫn thích.",
		"Bún chả hay phở... khó nghĩ quá.",
		"Ai cho đường vào phở là mình không chơi cùng.",
		"Đội mũ bảo hiểm xong tóc như tổ quạ.",
		"Kẹo lạc này ngon phết.",
		"Hồi bé mình mơ làm phi công cơ.",
		"Mình giảm cân từ hôm nay. À thôi, từ mai.",
		"Nhìn kìa, một xe chở cả cái tủ!",
		"Ông kia ngủ trên xe máy tài thật!",
		"Con chó kia đội mũ bảo hiểm kìa!",
		"Số nhà ở đây đánh kiểu gì thế không biết.",
		"Hà Nội không vội được đâu.",
		"Mình quên mất định đi đâu rồi. À, {to}!",
		"Sao ai cũng bấm còi thế nhỉ.",
		"Mua cốc trà đá mà giờ cũng quét mã.",
		"Hàng xóm vừa đổi mật khẩu wifi, buồn ghê.",
		"Bài này nghe chill phết.",
		"Nhà đất ở {here} giờ chắc đắt lắm.",
		"Tối qua mình mơ thấy trúng số.",
		"Điện thoại còn hai phần trăm pin...",
		"Bác bán xôi đầu ngõ hôm nay nghỉ, tiếc thế.",
		"Mình nuôi cây xương rồng mà nó cũng héo.",
		"Cuối tuần chỉ muốn ngủ thôi.",
		"Lương về hôm qua, hôm nay hết rồi.",
		"Tử vi bảo hôm nay mình gặp quý nhân.",
		"Mình đang học ghi-ta. Hàng xóm chuyển đi rồi.",
		"Hôm nay thứ mấy ấy nhỉ?",
		"Bà mình bảo ra đường nhớ nhìn hai bên.",
		"Cái áo này mặc trái từ sáng tới giờ à...",
		"Trà đá vỉa hè là nhất.",
		"Mấy ông đánh cờ kia ngồi từ sáng tới tối.",
		"Tự nhiên thèm ô mai quá.",
		"La la la... Hà Nội mùa này...",
		"Giá mà ngày nào cũng là chủ nhật.",
		"Ở {to} có hàng chè ngon lắm.",
	],
	"nervous": [
		"Mình ngồi sau hay bị hồi hộp lắm.",
		"Xe tải kìa! Xe tải kìa!",
		"Một... hai... ba... đếm cho đỡ sợ.",
		"Chậm mà chắc, chậm mà chắc...",
		"Mình nhắm mắt đây, tới thì gọi nhé.",
		"Lần trước bác tài buông cả hai tay, sợ quá.",
		"Nam mô a di đà Phật...",
	],
	"hurried": [
		"Mình có cuộc họp lúc... mười phút trước.",
		"Còn xa không nhỉ, còn xa không nhỉ...",
		"Sếp gọi lần thứ ba rồi...",
		"Kịp giờ là mình tip thêm đấy!",
		"Đáng lẽ phải dậy sớm hơn.",
		"Alo, em tới ngay đây, tới đầu ngõ rồi ạ!",
	],
	"daring": [
		"Vượt cái xe kia đi!",
		"Mình từng nhảy bungee rồi đấy!",
		"Gió mát quá! Nhanh nữa đi!",
		"Đi thế này mới gọi là đi chứ!",
		"Mình thích mấy đường nhiều cua.",
		"Uầy, phê thật sự!",
	],
	"touring": [
		"Mình phải thử cà phê trứng mới được!",
		"Sang đường ở đây đúng là một nghệ thuật.",
		"Mình chụp được ba trăm tấm rồi!",
		"Tấm nào cũng dính xe máy.",
		"Người ở đây thân thiện thật!",
		"Chắc mua ô mai về làm quà cho mẹ.",
	],
	"rain": [
		"Ướt hết giày rồi!",
		"Mưa thế này chỉ muốn ăn ngô nướng.",
		"Sáng nay dự báo bảo nắng mà!",
		"Quần áo phơi ở nhà chưa ai cất...",
	],
	"flood": [
		"Đường hay sông thế này?",
		"Nhấc chân cao lên không ướt hết!",
		"Có con cá kìa! À không, cái dép.",
	],
	"heat": [
		"Nắng thế này rán trứng trên yên được.",
		"Mong tới mùa thu quá.",
		"Tới nơi phải làm ngay cốc trà đá.",
	],
	"morning": [
		"Buồn ngủ quá...",
		"Mùi phở thơm quá!",
		"Loa phường gọi mình dậy từ năm giờ.",
	],
	"lunch": [
		"Trưa nay ăn gì nhỉ...",
		"Mùi bún chả ở đâu thơm thế không biết.",
	],
	"evening": [
		"Giờ này cả thành phố đổ ra đường.",
		"Hoàng hôn đẹp quá!",
		"Về nhà việc đầu tiên là nằm.",
	],
	"night": [
		"Hà Nội về đêm yên thật.",
		"Mình hơi sợ ma...",
		"Đói quá, thèm bát xôi đêm.",
		"Khuya rồi, chắc mẹ khóa cửa mất.",
	],
	"jam": [
		"Đứng đây chắc mọc rễ mất.",
		"Đi bộ có khi còn nhanh hơn.",
		"Đèn đỏ này đủ ăn hết bát phở.",
		"Tắc thế này thì đến Tết.",
	],
	"alley": [
		"Ngõ này không biết có ra được không.",
		"Hẹp thế này phải hít bụng vào.",
		"Bà kia nhìn mình kìa.",
		"Ai phơi quần áo thấp thế!",
	],
	"bridge": [
		"Trên này gió mát thật!",
		"Nhìn sông Hồng từ đây đẹp ghê.",
	],
	"district0": [
		"Ba mươi sáu phố phường, mình thuộc được ba.",
		"Hàng Mã mà chẳng thấy bán ngựa.",
		"Mình thề là từng thấy cụ rùa Hồ Gươm.",
	],
	"district1": [
		"Mấy ngôi nhà Pháp này đẹp nhỉ.",
	],
	"district3": [
		"Hồi bé mình được đi viếng Lăng Bác rồi.",
		"Khu này nhiều cây, mát thật.",
	],
	"district4": [
		"Tự nhiên thèm bánh tôm Hồ Tây.",
		"Đạp vịt ở hồ mỏi chân lắm mà vui.",
	],
	"district5": [
		"Khu này trà sữa mọc nhanh hơn cỏ.",
	],
	"district7": [
		"Nước lên là cả xóm dọn đồ lên gác.",
		"Ở đây ai cũng biết nhau thì phải.",
	],
	"district8": [
		"Ra đây thở mới thấy khác!",
		"Con trâu kia nhìn mình kìa!",
		"Về già mình sẽ ra đây trồng rau.",
	],
	"tet": [
		"Chết, mình chưa mua đào.",
		"Tết này lại bị hỏi bao giờ cưới...",
	],
	"football": [
		"Tối nay hai không, mình đoán thế!",
		"Thắng là cả phố đi bão đấy!",
	],
	"lantern": [
		"Mình là mình theo phe bánh dẻo.",
	],
	"airport": [
		"Hộ chiếu đâu rồi nhỉ... à, đây rồi!",
		"Không biết hành lý có quá cân không.",
		"Lần đầu mình đi máy bay đấy!",
		"Mong là chuyến bay không bị hoãn.",
		"Máy bay to thế mà bay được, lạ thật.",
	],
	"village": [
		"Về quê là phải ăn cơm mẹ nấu!",
		"Mùi lúa chín thơm thật!",
		"Hồi bé mình hay bắt cá ở ao làng.",
		"Ngoài này thở dễ hơn hẳn trong phố.",
		"Bà mình gói bánh chưng ngon nhất làng.",
	],
	"tour": [
		"Mình có cả danh sách chỗ phải đi đây!",
		"Đi hết chỗ này rồi đi ăn kem Tràng Tiền!",
		"Sách bảo chỗ này đẹp nhất lúc sáng sớm.",
		"Đi xe máy ngắm phố là thích nhất!",
	],
	"police": [
		"Ơ, hình như người ta đuổi theo mình!",
		"Mình chỉ là khách thôi nhé, không quen đâu!",
	],
	"load": [
		"Hộp này lấn hết chỗ của mình rồi!",
		"Không biết trong hộp có gì ăn được không.",
	],
	"near": [
		"Hình như sắp tới rồi!",
		"{to} kia rồi!",
	],
}
const OFTEN := 0.6                 ## how often they talk about what is going on instead of anything at all

static func count() -> int:
	return TALK.values().reduce(func(n, l): return n + l.size(), 0)

## A line they have not said yet. `about`: the lists that fit right now. `told`: lines used so far.
static func pick(about: Array, told: Array, rng: RandomNumberGenerator) -> String:
	var now := []
	for k in about:
		for l in TALK.get(k, []):
			if not l in told:
				now.append(l)
	var rest: Array = TALK.any.filter(func(l): return not l in told)
	if rest.is_empty():
		told.clear()
		rest = TALK.any
	var from: Array = now if not now.is_empty() and rng.randf() < OFTEN else rest
	var line: String = from[rng.randi() % from.size()]
	told.append(line)
	return line
