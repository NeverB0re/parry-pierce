extends RefCounted
## 요새 판정과 아트가 공유하는 기존 좌표. 보스/아트의 순환 preload를 피한다.
const REACTOR_POS := Vector2(0,-1550)
const CORE_R := 58.0
const BATTERIES := [Vector2(-690,-2230),Vector2(690,-2230)]
const BARREL_TIPS := [Vector2(-790,-2350),Vector2(790,-2350)]
const BARREL_LEN := 156.0
const SILOS := [Vector2(-880,-1380),Vector2(880,-1380)]
const SPIRE_TOP := Vector2(0,-2800)
const BG_GUNS := [Vector2(-930,-2610),Vector2(930,-2610)]
const REAR_PIVOTS := [Vector2(-875,-2520),Vector2(875,-2520)]
const REAR_BARREL_LEN := 210.0
const SPIRE_BARREL_LEN := 104.0
const PORT_BARREL_LEN := 90.0
const TIERS := [[1150.0,1100.0,-420.0,-1150.0],[960.0,900.0,-1150.0,-1950.0],[790.0,710.0,-1950.0,-2700.0]]
const CASEMATE := Rect2(-250,-1750,500,400)
const SEG_ORDER := [0,4,2,6,1,5,3,7]
