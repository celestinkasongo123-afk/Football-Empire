extends RefCounted
## National flags from a compact description, rasterised once per country.
## h/v: equal or weighted bands. r: rectangle. c: circle. s: star. p: polygon.
## Fine emblems are reduced to a simple mark, because flags are drawn small.

const Style = preload("res://ui/style.gd")
const UNION = "r:0,0,30,20,012169;p:ffffff,0,0,3.6,0,30,17.6,30,20,26.4,20,0,2.4;p:ffffff,30,0,26.4,0,0,17.6,0,20,3.6,20,30,2.4;r:12,0,6,20,ffffff;r:0,7,30,6,ffffff;r:13.2,0,3.6,20,c8102e;r:0,8.2,30,3.6,c8102e"
const FLAGS = {
	"DR Congo":"h:007fff;p:f7d618,0,40,0,29,43.5,0,60,0,60,11,16.5,40;p:ce1021,0,40,0,32,48,0,60,0,60,8,12,40;s:9,9,7,f7d618",
	"Nigeria":"v:008751,ffffff,008751","Morocco":"h:c1272d;s:30,20.5,9,006233;s:30,20.5,5.4,c1272d",
	"Senegal":"v:00853f,fdef42,e31b23;s:30,20.5,6,00853f","Ghana":"h:ce1126,fcd116,006b3f;s:30,20.5,6.4,000000",
	"Egypt":"h:ce1126,ffffff,000000;p:c09300,27,16,33,16,34,22,30,25,26,22","Algeria":"v:006233,ffffff;c:30,20,9.4,d21034;c:32.6,20,7.6,ffffff;r:30,12,3,16,ffffff00;s:34.5,20.2,4.4,d21034",
	"Cameroon":"v:007a5e,ce1126,fcd116;s:30,20.5,6,fcd116","England":"h:ffffff;r:26,0,8,40,ce1124;r:0,16,60,8,ce1124",
	"France":"v:0055a4,ffffff,ef4135","Germany":"h:000000,dd0000,ffce00","Italy":"v:009246,ffffff,ce2b37",
	"Portugal":"v:006600*2,ff0000*3;c:24,20,7.4,ffcc00;c:24,20,5,ff0000;r:21.6,17,4.8,5.6,ffffff;r:22.8,18.2,2.4,3,003399",
	"Spain":"h:aa151b,f1bf00*2,aa151b;r:15,15.5,7,9,aa151b;r:16.6,17,3.8,5.4,f1bf00","Netherlands":"h:ae1c28,ffffff,21468b",
	"Belgium":"v:000000,fae042,ed2939","Brazil":"h:009b3a;p:fedf00,30,4,55,20,30,36,5,20;c:30,20,8.6,002776;p:ffffff,21.6,18,30,17,38.4,21.6,38,23.2,30,18.8,21.4,19.8",
	"Argentina":"h:74acdf,ffffff,74acdf;c:30,20,4.2,f6b40e","Colombia":"h:fcd116*2,003893,ce1126",
	"Uruguay":"h:ffffff,0038a8,ffffff,0038a8,ffffff,0038a8,ffffff,0038a8,ffffff;r:0,0,22,22.2,ffffff;c:11,11,6.4,fcd116;c:11,11,4.4,f0b000",
	"Peru":"v:d91023,ffffff,d91023","Chile":"h:ffffff,d52b1e;r:0,0,20,20,0039a6;s:10,10.4,6,ffffff",
	"Ecuador":"h:ffdd00*2,034ea2,ed1c24;c:30,19,5.4,7a5a2b;c:30,19,3.4,7fc4e8","Paraguay":"h:d52b1e,ffffff,0038a8;c:30,20,4.8,009b3a;c:30,20,3.4,ffffff;s:30,20.2,2.6,fedf00",
	"Japan":"h:ffffff;c:30,20,11.6,bc002d","South Korea":"h:ffffff;c:30,20,9.4,cd2e3a;p:0047a0,20.8,18.4,25,22.4,30,20,35,17.6,39.2,21.6,37.4,26,33,29,28,29.2,23.4,26.6,21,23;p:000000,11,9,15.4,4.4,16.8,5.6,12.4,10.2;p:000000,49,31,44.6,35.6,43.2,34.4,47.6,29.8;p:000000,49,9,44.6,4.4,43.2,5.6,47.6,10.2;p:000000,11,31,15.4,35.6,16.8,34.4,12.4,29.8",
	"Australia":"h:012169;@;s:15,30,5.6,ffffff;s:45,33,3,ffffff;s:38,17,3,ffffff;s:45,7,3,ffffff;s:52,15,3,ffffff",
	"Iran":"h:239f40,ffffff,da0000;c:30,20,3.6,da0000;c:30,20,2.2,ffffff;r:29.4,16.6,1.2,6.8,da0000",
	"Qatar":"h:8a1538;p:ffffff,0,0,16,0,22,2.2,16,4.4,22,6.7,16,8.9,22,11.1,16,13.3,22,15.6,16,17.8,22,20,16,22.2,22,24.4,16,26.7,22,28.9,16,31.1,22,33.3,16,35.6,22,37.8,16,40,0,40",
	"Saudi Arabia":"h:006c35;r:17,25,26,1.8,ffffff;r:17,23.6,2,4.6,ffffff","Iraq":"h:ce1126,ffffff,000000;s:21,20.3,3,007a3d;s:30,20.3,3,007a3d;s:39,20.3,3,007a3d",
	"Uzbekistan":"h:0099b5*10,ce1126*.8,ffffff*10,ce1126*.8,1eb53a*10;c:9,6.4,4.6,ffffff;c:10.8,6.4,4,0099b5;s:19,4,1.7,ffffff;s:24,4,1.7,ffffff;s:19,9,1.7,ffffff;s:24,9,1.7,ffffff",
	"USA":"h:b22234,ffffff,b22234,ffffff,b22234,ffffff,b22234,ffffff,b22234,ffffff,b22234,ffffff,b22234;r:0,0,25,21.5,3c3b6e;s:4,4,1.7,ffffff;s:10,4,1.7,ffffff;s:16,4,1.7,ffffff;s:22,4,1.7,ffffff;s:7,8.4,1.7,ffffff;s:13,8.4,1.7,ffffff;s:19,8.4,1.7,ffffff;s:4,12.8,1.7,ffffff;s:10,12.8,1.7,ffffff;s:16,12.8,1.7,ffffff;s:22,12.8,1.7,ffffff;s:7,17.2,1.7,ffffff;s:13,17.2,1.7,ffffff;s:19,17.2,1.7,ffffff",
	"Canada":"v:ff0000,ffffff*2,ff0000;p:ff0000,30,7,32.4,11.6,35,10.4,34,17,37.2,14,38,16,42,15.4,40.6,19.4,42.4,20.4,36.4,25.4,37,27.6,30.7,26.7,30.9,32,29.1,32,29.3,26.7,23,27.6,23.6,25.4,17.6,20.4,19.4,19.4,18,15.4,22,16,22.8,14,26,17,25,10.4,27.6,11.6",
	"Mexico":"v:006847,ffffff,ce1126;c:30,20,4.6,8c5a2b;c:30,18.6,2.4,ffffff;p:006847,25.4,22,30,26,34.6,22,34,24.6,30,27.4,26,24.6",
	"Jamaica":"h:009b3a;p:000000,0,0,30,20,0,40;p:000000,60,0,30,20,60,40;p:fed100,0,0,6,0,60,36,60,40,54,40,0,4;p:fed100,60,0,54,0,0,36,0,40,6,40,60,4",
	"Panama":"h:ffffff;r:30,0,30,20,da121a;r:0,20,30,20,072357;s:15,10.4,5.4,072357;s:45,30.4,5.4,da121a","Costa Rica":"h:002b7f,ffffff,ce1126*2,ffffff,002b7f",
	"Honduras":"h:0073cf,ffffff,0073cf;s:30,20.2,2.4,0073cf;s:23,17.4,2.4,0073cf;s:37,17.4,2.4,0073cf;s:23,23.4,2.4,0073cf;s:37,23.4,2.4,0073cf",
	"Guatemala":"v:4997d0,ffffff,4997d0;c:30,20,4.4,5a8c3c;c:30,20,2.8,ffffff",
	"Sweden":"h:006aa7;r:17,0,8,40,fecc00;r:0,16,60,8,fecc00","Austria":"h:ed2939,ffffff,ed2939","Turkey":"h:e30a17;c:22,20,10,ffffff;c:24.8,20,8,e30a17;s:35.4,20,4.6,ffffff",
	"Poland":"h:ffffff,dc143c","Switzerland":"h:d52b1e;r:26,9,8,22,ffffff;r:19,16,22,8,ffffff","Norway":"h:ba0c2f;r:16,0,10,40,ffffff;r:0,15,60,10,ffffff;r:18.5,0,5,40,00205b;r:0,17.5,60,5,00205b",
	"Guinea":"v:ce1126,fcd116,009460","Ukraine":"h:0057b7,ffd700","Ireland":"v:169b62,ffffff,ff883e","Czech Republic":"h:ffffff,d7141a;p:11457e,0,0,30,20,0,40",
	"Scotland":"h:005eb8;p:ffffff,0,0,5.4,0,60,36.4,60,40,54.6,40,0,3.6;p:ffffff,60,0,54.6,0,0,36.4,0,40,5.4,40,60,3.6","Russia":"h:ffffff,0039a6,d52b1e",
	"Denmark":"h:c8102e;r:17,0,7,40,ffffff;r:0,16.5,60,7,ffffff","Croatia":"h:ff0000,ffffff,171796;r:24,11,12,13,ff0000;r:27,11,3,3.2,ffffff;r:33,11,3,3.2,ffffff;r:24,14.2,3,3.2,ffffff;r:30,14.2,3,3.2,ffffff;r:27,17.4,3,3.2,ffffff;r:33,17.4,3,3.2,ffffff;r:24,20.6,3,3.4,ffffff;r:30,20.6,3,3.4,ffffff",
	"Greece":"h:0d5eaf,ffffff,0d5eaf,ffffff,0d5eaf,ffffff,0d5eaf,ffffff,0d5eaf;r:0,0,22,22.2,0d5eaf;r:9,0,4.4,22.2,ffffff;r:0,8.9,22,4.4,ffffff","Hungary":"h:cd2a3e,ffffff,436f4d",
	"Serbia":"h:c6363c,0c4076,ffffff;p:c6363c,18,11,28,11,28,21,23,27,18,21;p:ffffff,20.6,14,25.4,14,25.4,20.4,23,23.4,20.6,20.4","Wales":"h:ffffff,00ad36;p:c8102e,14,24,20,17,27,14,33,10,36,15,44,12,41,18,46,23,40,24,38,31,34,26,27,27,23,32,21,26",
	"Venezuela":"h:fcd116,003da5,cf142b;s:18,22,1.8,ffffff;s:22,19,1.8,ffffff;s:27,17.4,1.8,ffffff;s:33,17.4,1.8,ffffff;s:38,19,1.8,ffffff;s:42,22,1.8,ffffff",
	"Suriname":"h:377e3f*2,ffffff,b40a2d*4,ffffff,377e3f*2;s:30,20.4,6,ecc81d",
	"Angola":"h:cc092f,000000;s:32,17,4,ffcb00;c:27,22,5,ffcb00;c:28.6,20.6,4.6,cc092f",
	"Bulgaria":"h:ffffff,00966e,d62612",
	"Guinea-Bissau":"h:fcd116,009e49;r:0,0,20,40,ce1126;s:10,20.4,5.4,000000",
	"Israel":"h:ffffff;r:0,5,60,6,0038b8;r:0,29,60,6,0038b8;p:0038b8,30,13,36,23.4,24,23.4;p:0038b8,30,27,24,16.6,36,16.6;p:ffffff,30,17,33,22,27,22",
	"Burkina Faso":"h:ef2b2d,009e49;s:30,20.4,6,fcd116",
	"Indonesia":"h:ce1126,ffffff",
	"Togo":"h:006a4e,ffce00,006a4e,ffce00,006a4e;r:0,0,24,24,d21034;s:12,12.4,7,ffffff",
	"Montenegro":"h:d4af3a*1,c40308*9,d4af3a*1;p:d4af3a,30,11,38,15,36,25,30,30,24,25,22,15",
	"North Macedonia":"h:d20000;p:ffe600,30,20,0,16,0,24;p:ffe600,30,20,60,16,60,24;p:ffe600,30,20,26,0,34,0;p:ffe600,30,20,26,40,34,40;p:ffe600,30,20,0,0,8,0;p:ffe600,30,20,52,0,60,0;p:ffe600,30,20,0,40,8,40;p:ffe600,30,20,52,40,60,40;c:30,20,7,d20000;c:30,20,5.8,ffe600",
	"Comoros":"h:ffd100,ffffff,ce1126,003da5;p:009639,0,0,30,20,0,40;c:9,20,5.4,ffffff;c:11.4,20,5,009639",
	"Cyprus":"h:ffffff;p:d57800,18,18,26,15,42,9,36,18,33,23,24,24,19,22;p:4e5b31,22,28,30,31,38,28,30,33",
	"Mauritania":"h:d01c1f*1,00a95c*5,d01c1f*1;c:30,19,8,ffd700;c:30,16.4,8,00a95c;s:30,15,3,ffd700",
	"Luxembourg":"h:ed2939,ffffff,00a1de",
	"Zimbabwe":"h:006400,ffd200,d40000,000000,d40000,ffd200,006400;p:000000,0,0,22,20,0,40;p:ffffff,0,1.6,20,20,0,38.4;s:7,20.4,4.4,d40000",
	"Mozambique":"h:009639*6,ffffff*1,000000*6,ffffff*1,ffd100*6;p:d21034,0,0,26,20,0,40;s:9,20.4,5,ffd100",
	"Gabon":"h:009e60,fcd116,3a75c4",
	"Syria":"h:007a3d,ffffff,000000;s:18,20.3,3,ce1126;s:30,20.3,3,ce1126;s:42,20.3,3,ce1126",
	"Armenia":"h:d90012,0033a0,f2a800",
	"Malta":"v:ffffff,cf142b;r:4,5,8,2.4,9aa0a8;r:6.8,2.2,2.4,8,9aa0a8",
	"Estonia":"h:0072ce,000000,ffffff",
	"Dominican Republic":"h:002d62*3,ffffff*1,ce1126*3;r:33.6,0,26.4,17,ce1126;r:0,23,26.4,17,ce1126;r:33.6,23,26.4,17,002d62;r:26.4,0,7.2,40,ffffff;r:0,17,60,6,ffffff",
	"Zambia":"h:198a00;r:42,16,6,24,de2010;r:48,16,6,24,000000;r:54,16,6,24,ef7d00;p:ef7d00,45,8,51,6,57,8,51,11",
	"Congo":"h:009543;p:fbde4a,0,40,38,0,60,0,22,40;p:dc241f,22,40,60,0,60,40",
	"Benin":"h:fcd116,e8112d;r:0,0,24,40,008751",
	"Libya":"h:e70013,000000*2,239e46;c:28,20,4.6,ffffff;c:29.4,20,4,000000;s:33.4,20.2,2.4,ffffff",
	"Latvia":"h:9e3039*2,ffffff,9e3039*2",
	"Lithuania":"h:fdb913,006a44,c1272d",
	"Bolivia":"h:d52b1e,f9e300,007934",
	"Belarus":"h:c8313e*2,4aa657*1;r:0,0,6,40,ffffff;r:2,0,2,40,c8313e",
	"Azerbaijan":"h:0092bc,e4002b,00af66;c:28,20,4.6,ffffff;c:29.4,20,3.8,e4002b;s:33.4,20.2,2.4,ffffff",
	"Kenya":"h:000000*6,ffffff*1,bb0000*6,ffffff*1,006600*6;p:bb0000,30,8,36,20,30,32,24,20;p:ffffff,29.4,11,30.6,11,30.6,29,29.4,29",
	"Cape Verde":"h:003893*6,ffffff*1,cf2027*1,ffffff*1,003893*3;s:22,14.5,2,f7d116;s:27,16.5,2,f7d116;s:30,21,2,f7d116;s:29,26,2,f7d116;s:25,30,2,f7d116;s:19,30,2,f7d116;s:15,26,2,f7d116;s:14,21,2,f7d116;s:17,16.5,2,f7d116",
	"Curaçao":"h:002b7f*5,f9e814*1,002b7f*2;s:9,8,3,ffffff;s:17,15,4.4,ffffff",
	"Haiti":"h:00209f,d21034;r:22,13,16,14,ffffff;r:29,16,2,8,016a16;c:30,16,3,016a16",
	"Jordan":"h:000000,ffffff,007a3d;p:ce1126,0,0,30,20,0,40;s:10,20.4,3.6,ffffff",
	"New Zealand":"h:012169;@;s:46,8,3.4,ffffff;s:46,8,2.4,c8102e;s:39,18,3.4,ffffff;s:39,18,2.4,c8102e;s:53,16,3.4,ffffff;s:53,16,2.4,c8102e;s:46,32,4,ffffff;s:46,32,3,c8102e",
	"Côte d'Ivoire":"v:f77f00,ffffff,009e60","Slovakia":"h:ffffff,0b4ea2,ee1c25;p:ffffff,10,8,27,8,27,22,18.5,32,10,22;p:ee1c25,11.6,9.6,25.4,9.6,25.4,21.4,18.5,29.6,11.6,21.4;r:17.4,12,2.2,13,ffffff;r:14.6,15.6,7.8,2,ffffff",
	"Bosnia and Herzegovina":"h:002395;p:fecb00,16,0,50,0,50,34;s:16,4,2.2,ffffff;s:22,10,2.2,ffffff;s:28,16,2.2,ffffff;s:34,22,2.2,ffffff;s:40,28,2.2,ffffff","Northern Ireland":"h:ffffff;r:26,0,8,40,ce1124;r:0,16,60,8,ce1124;s:30,20.4,6,ffffff",
	"Romania":"v:002b7f,fcd116,ce1126","Slovenia":"h:ffffff,005da4,ed1c24;p:005da4,10,7,20,7,20,15,15,20,10,15;p:ffffff,11.4,14.6,15,9.6,18.6,14.6,15,18.2","Albania":"h:e41e20;p:000000,30,8,33,13,40,10,38,17,43,20,37,24,34,32,30,28,26,32,23,24,17,20,22,17,20,10,27,13",
	"Mali":"v:14b53a,fcd116,ce1126","Finland":"h:ffffff;r:17,0,9,40,003580;r:0,15.5,60,9,003580","Iceland":"h:02529c;r:16,0,10,40,ffffff;r:0,15,60,10,ffffff;r:18.5,0,5,40,dc1e35;r:0,17.5,60,5,dc1e35",
	"South Africa":"h:de3831,002395;p:ffffff,0,0,8,0,30,13,60,13,60,27,30,27,8,40,0,40;p:007a4d,0,0,3,0,29,16,60,16,60,24,29,24,3,40,0,40;p:ffb612,0,7,20,20,0,33;p:000000,0,10.4,15,20,0,29.6",
	"Tunisia":"h:e70013;c:30,20,9.4,ffffff;c:30,20,6.8,e70013;c:32,20,5.4,ffffff;s:32.6,20,3.6,e70013","Kosovo":"h:244aa5;p:d0a650,25,14,33,12,37,17,35,23,30,29,25,25,22,19;s:18,8,1.8,ffffff;s:24,6,1.8,ffffff;s:30,5.4,1.8,ffffff;s:36,6,1.8,ffffff;s:42,8,1.8,ffffff",
	"Georgia":"h:ffffff;r:26,0,8,40,ff0000;r:0,16,60,8,ff0000;r:11,6,4,8,ff0000;r:9,8,8,4,ff0000;r:45,6,4,8,ff0000;r:43,8,8,4,ff0000;r:11,26,4,8,ff0000;r:9,28,8,4,ff0000;r:45,26,4,8,ff0000;r:43,28,8,4,ff0000",
	"Gambia":"h:ce1126*6,ffffff,0c1c8c*4,ffffff,3a7728*6",
	"China":"h:de2910;s:10,10.4,6,ffde00;s:20,4,2,ffde00;s:24,8,2,ffde00;s:24,14,2,ffde00;s:20,18,2,ffde00",
	"United Arab Emirates":"h:00732f,ffffff,000000;r:0,0,16,40,ff0000",
	"Oman":"h:ffffff,db161b,008000;r:0,0,16,40,db161b;s:8,7,4,ffffff",
	"Bahrain":"h:ce1126;p:ffffff,0,0,16,0,24,4,16,8,24,12,16,16,24,20,16,24,24,28,16,32,24,36,16,40,0,40",
	"Thailand":"h:a51931,f4f5f8,2d2a4a*2,f4f5f8,a51931","Vietnam":"h:da251d;s:30,21,12,ffff00",
	"India":"h:ff9933,ffffff,138808;c:30,20,5,000080;c:30,20,4,ffffff;c:30,20,1.2,000080","Kuwait":"h:007a3d,ffffff,ce1126;p:000000,0,0,15,13.3,15,26.7,0,40",
	"El Salvador":"h:0f47af,ffffff,0f47af;c:30,20,4.4,3f8f4f;c:30,20,2.8,ffd700","Trinidad and Tobago":"h:da1a35;p:ffffff,0,0,20,0,60,40,40,40;p:000000,3,0,17,0,57,40,43,40",
	"Sierra Leone":"h:1eb53a,ffffff,0072c6","Uganda":"h:000000,fcdc04,d90000,000000,fcdc04,d90000;c:30,20,6,ffffff;c:30,20,2.6,9c5a2b"
}
const ALIAS = {"United States":"USA","Congo DR":"DR Congo","Türkiye":"Turkey","Korea Republic":"South Korea"}
static var cache := {}

static func _star(x: float, y: float, r: float) -> String:
	var out := ""
	for i in 10:
		var k := r if i%2==0 else r*.40
		out += "%.2f,%.2f "%[x+k*sin(i*PI/5),y-k*cos(i*PI/5)]
	return out

static func _shapes(text: String) -> String:
	var svg := ""
	for part in text.replace("@",UNION).split(";"):
		var kind := part.left(1)
		var v := part.substr(2).split(",")
		match kind:
			"h","v":
				var total := 0.0
				for band in v: total += float(band.get_slice("*",1)) if "*" in band else 1.0
				var at := 0.0
				for band in v:
					var span := (float(band.get_slice("*",1)) if "*" in band else 1.0)/total
					if kind=="h": svg += '<rect x="0" y="%.3f" width="60" height="%.3f" fill="#%s"/>'%[at*40,span*40+.05,band.left(6)]
					else: svg += '<rect x="%.3f" y="0" width="%.3f" height="40" fill="#%s"/>'%[at*60,span*60+.05,band.left(6)]
					at += span
			"r":
				if v[4].length()==6: svg += '<rect x="%s" y="%s" width="%s" height="%s" fill="#%s"/>'%[v[0],v[1],v[2],v[3],v[4]]
			"c": svg += '<circle cx="%s" cy="%s" r="%s" fill="#%s"/>'%[v[0],v[1],v[2],v[3]]
			"s": svg += '<polygon points="%s" fill="#%s"/>'%[_star(float(v[0]),float(v[1]),float(v[2])),v[3]]
			"p": svg += '<polygon points="%s" fill="#%s"/>'%[" ".join(v.slice(1)),v[0]]
	return svg

static func texture(country: String) -> Texture2D:
	country = ALIAS.get(country,country)
	if not FLAGS.has(country): return null
	if not cache.has(country):
		var image := Image.new()
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="180" height="120" viewBox="0 0 60 40">'+_shapes(FLAGS[country])+'</svg>')
		image.generate_mipmaps()
		cache[country] = ImageTexture.create_from_image(image)
	return cache[country]

## Draws the flag inside `area` at 3:2 and returns its width, or 0 when the
## country has no flag here.
static func paint(c: CanvasItem, area: Rect2, country: String, lean := true) -> float:
	var art := texture(country)
	if art == null: return 0.0
	var h := minf(area.size.y,area.size.x/1.5)
	var w := h*1.5
	var box := Rect2(area.position+Vector2(0,(area.size.y-h)*.5),Vector2(w,h))
	var cut := h*Style.SLANT if lean else 0.0
	var points := Style.shape(box,0,cut)
	var uvs := PackedVector2Array()
	for p in points: uvs.append((p-box.position)/box.size)
	c.draw_polygon(points,[Color.WHITE],uvs,art)
	points.append(points[0])
	c.draw_polyline(points,Color("ffffff70"),1.3,true)
	return w
