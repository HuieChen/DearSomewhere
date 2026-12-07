extends RefCounted
## Catalogue restored from the September observatory. Source JPEGs stay intact.
static func entries()->Array:
	return [
		{"id":"pillars","zh":"创生之柱","en":"Pillars of Creation","credit":"NASA, ESA/Hubble and the Hubble Heritage Team","source":"https://esahubble.org/images/heic1501a/","license":"CC BY 4.0","note_zh":"恒星在气体与尘埃中诞生，附近年轻恒星的辐射又在侵蚀这些云柱。","note_en":"Stars form within these clouds of gas and dust, while radiation from nearby young stars erodes the pillars."},
		{"id":"eta_carinae","zh":"船底座 η 星","en":"Eta Carinae","credit":"NASA, ESA, Hubble; Processing & License: Judy Schmidt","source":"https://science.nasa.gov/image-detail/etacarinae-hubbleschmidt-1764/","license":"CC BY 2.0","note_zh":"明亮恒星周围的两瓣物质来自一次猛烈喷发。这里保存的是观测照片。","note_en":"The two lobes around this bright star were expelled in a violent eruption. This is an observation photograph."},
		{"id":"crab","zh":"蟹状星云","en":"Crab Nebula","credit":"Image: NASA, ESA, STScI, William Blair (JHU); Image Processing: Joseph DePasquale (STScI)","source":"https://science.nasa.gov/asset/hubble/crab-nebula-2024/","license":"NASA / ESA image-use terms","note_zh":"恒星爆炸留下的气体丝仍向外扩张。不同滤镜记录的信息构成了这张照片的颜色。","note_en":"Filaments left by an exploded star continue to expand. The colours combine information recorded through different filters."},
		{"id":"cygnus_loop","zh":"天鹅座环","en":"Cygnus Loop","credit":"NASA, ESA, Ravi Sankrit (STScI); Image Processing: Joseph DePasquale (STScI)","source":"https://science.nasa.gov/asset/hubble/cygnus-loop/","license":"NASA / ESA image-use terms","note_zh":"细长的发光气体丝，是超新星冲击波穿过周围物质留下的痕迹。","note_en":"These fine glowing filaments trace a supernova shock wave passing through surrounding material."},
		{"id":"casa","zh":"仙后座 A","en":"Cassiopeia A","credit":"X-ray: NASA/CXC/Meiji Univ./T. Sato et al.; Image Processing: NASA/CXC/SAO/N. Wolk","source":"https://chandra.harvard.edu/photo/2025/casa/","license":"NASA / SAO image-use terms","note_zh":"这张 X 射线图像让爆炸遗迹中的物质分布显现出来。颜色用于区分观测信息。","note_en":"This X-ray image reveals material in an explosion's remnant. Its colours distinguish different observation data."}
	]

static func constellations()->Array:
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/observatory/constellations.json"))
	return parsed if parsed is Array else []
