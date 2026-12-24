## loop_b's edges as measured (tests/rally/edges_measure.gd). Written by tests/make_rally_edges.gd: do not edit by
## hand. The numbers are 64-bit floats in base64, so that not one bit is lost on the way through a script.
extends RefCounted

## Where the outer side's grass begins along the road and how long it runs, in tiles.
const OPEN: Array[String] = [
	"rHuAheeMPEBgil+sBU8oQA==",
]
## Depths at the samples, in tiles: the outer side and the inner one.
const OUTER: Array[String] = [
	"zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczM",
	"zMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D8WX/GC46zcP3bLzMzMzNw/zczMzMzM",
	"3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D+2zMzMzMzcP3LMzMzMzNw/tszMzMzM3D8tzMzMzMzcP7vLzMzMzNw/zczMzMzM3D/N",
	"zMzMzMzcP6TLzMzMzNw/iMzMzMzM3D/yFX+OoLbcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzM",
	"zMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcPzuoA1lpotw/zczMzMzM3D/yFV/Ry8zcP83MzMzMzNw/zczM1qHf2z+DOqgL8V3X",
	"PzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8WX/E1JcbTP4Q6qFuUA9o/zczMzMzM3D/NzMzMzMzcP83M",
	"zMzMzNw/zczMzMzM3D/NzMzMzMzcP83M7Eggutw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzM",
	"zNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/",
	"zczMzMzM3D/yFR+Mm7TcP83MzMzMzNw/zczMzMzM3D8WXzEDjMbcPzuoo48cyNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczM",
	"zMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM",
	"3D/NzMzMzMzcP83MzMzMzNw/O6g4ikfM3D/yFR9DALzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/N",
	"zMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/O6iDGT2Y3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzM",
	"zMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzc",
	"P83MzMzMzNw/zczMzMzM3D87qMN1FqDcP83MzMzMzNw/180gCsHF2D89uL+SWmfSP3pFvTboEcg/MzMzMzMzwz8zMzMzMzPDPzMz",
	"MzMzM8M/MzMzMzMzwz8zMzMzMzPDPzMzMzMzM8M/MzMzMzMzwz8zMzMzMzPDPzMzMzMzM8M/MzMzMzMzwz8zMzMzMzPDP3oa7Lyo",
	"8Mw/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/",
	"8RVf0fwX1D/NzMyY5wHaP83MzMzMzNw/zczMzMzM3D+EOhipvcTcP83MDGAbv9w/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczM",
	"zMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM",
	"3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/N",
	"zMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/hDro5byp3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzM",
	"zMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzc",
	"P83M7PO5u9w/",
]
const INNER: Array[String] = [
	"Fl/xPS+A2j/xFV+BPHLVPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMz",
	"MzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z9e8RU/b2HTP83MzKz9X9k/O6iDmOR23D/NzMzMzMzcP83MzMzMzNw/W8zMzMzM",
	"3D9yzMzMzMzcP7vLzMzMzNw/iMzMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/iMzMzMzM3D+k",
	"y8zMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP1/xFfvLvto/Fl/xFXQJ1T8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMz",
	"MzPTPzMzMzMzM9M/gzqoA8VH1j/yFV8zoXjbP83MzMzMzNw/Fl/xNcrM3D/NzMzMzMzcPzuog5dgl9w/zczMzMzM3D/NzMzMzMzc",
	"P83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/qIMaFUnF3D9f8SUkHMXcP83M",
	"zMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/8RVfGc+N2j/xFV/BoYvVPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMz",
	"M9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z+DOqijAFHTP4Q6qGOWT9k/",
	"8hVf++d83D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/hDqoQznv2T/MzMxc3HbUPzMzMzMzM9M/MzMz",
	"MzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz",
	"0z/2AF0ky6PPP562Z3TkAr8/7FG4HoXrsT/sUbgeheuxP+xRuB6F67E/7FG4HoXrsT/sUbgeheuxP+xRuB6F67E/7FG4HoXrsT/s",
	"UbgeheuxP+xRuB6F67E/7FG4HoXrsT/sUbgeheuxP+xRuB6F67E/AJqlnzqZwT/UX+fEyd3QP83MzMx2utY/MzMzMzMz0z8zMzMz",
	"MzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPT",
	"P4Q6qFvnsdg/hDqoSWVC3D/NzMzMzMzcP83MzMzMzNw/X/GV8wef3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83M",
	"zMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzM",
	"zNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/",
	"zczMzMzM3D/NzMzMzMzcP4Q6iPCiw9w/zczslzTA3D/NzMzMzMzcP83MzMzMzNw/OqiD6vQv2j/xFV+hu2rUPzMzMzMzM9M/MzMz",
	"MzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz",
	"0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8zMzMzMzPTPzMzMzMzM9M/MzMzMzMz0z8z",
	"MzMzMzPTPzMzMzMzM9M/MzMzMzMz0z/xFV9hP47WP/IVX0FfKts/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzM",
	"zMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzcP83MzMzMzNw/zczMzMzM3D/NzMzMzMzc",
	"P83MzMzMzNw/",
]


static func numbers(chunks: Array[String]) -> PackedFloat64Array:
	return Marshalls.base64_to_raw("".join(PackedStringArray(chunks))).to_float64_array()
