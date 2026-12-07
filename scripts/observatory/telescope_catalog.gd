extends RefCounted
## Catalogue restored from the September observatory. Source JPEGs stay intact.
static func entries()->Array:
	var rows:Array = [
		{"id":"pillars","zh":"创生之柱","en":"Pillars of Creation","credit":"NASA, ESA/Hubble and the Hubble Heritage Team","source":"https://esahubble.org/images/heic1501a/","license":"CC BY 4.0","note_zh":"恒星在气体与尘埃中诞生，附近年轻恒星的辐射又在侵蚀这些云柱。","note_en":"Stars form within these clouds of gas and dust, while radiation from nearby young stars erodes the pillars."},
		{"id":"eta_carinae","image":"carina_4k.jpg","zh":"船底座星云 · 宇宙悬崖","en":"Carina · Cosmic Cliffs","credit":"NASA, ESA, CSA, and STScI","source":"https://esawebb.org/images/weic2205a/","license":"CC BY 4.0"},
		{"id":"crab","zh":"蟹状星云","en":"Crab Nebula","credit":"Image: NASA, ESA, STScI, William Blair (JHU); Image Processing: Joseph DePasquale (STScI)","source":"https://science.nasa.gov/asset/hubble/crab-nebula-2024/","license":"NASA / ESA image-use terms","note_zh":"恒星爆炸留下的气体丝仍向外扩张。不同滤镜记录的信息构成了这张照片的颜色。","note_en":"Filaments left by an exploded star continue to expand. The colours combine information recorded through different filters."},
		{"id":"cygnus_loop","image":"veil_4k.jpg","zh":"面纱星云 · 天鹅座环","en":"Veil Nebula · Cygnus Loop","credit":"ESA/Hubble & NASA, Z. Levay","source":"https://esahubble.org/images/potw2113a/","license":"CC BY 4.0"},
		{"id":"casa","image":"casa_4k.jpg","zh":"仙后座 A","en":"Cassiopeia A","credit":"NASA, ESA, CSA, STScI, D. Milisavljevic (Purdue University), T. Temim (Princeton University), I. De Looze (University of Gent)","source":"https://esawebb.org/images/weic2330a/","license":"CC BY 4.0"}
	]

	return rows
