extends RefCounted
static var textures: Dictionary={}
static func icon(kind: String,cursor:=false) -> Texture2D:
	var key:=kind+str(cursor)
	if textures.has(key): return textures[key]
	var body: String
	if kind=="flower":
		body='<path d="M17 40Q21 26 24 12M19 31Q4 19 9 32Q12 38 19 31M21 27Q36 17 37 27Q33 35 21 27" fill="url(#leaf)" stroke="#31482a" stroke-width="1.2"/><g stroke="#7e412e" stroke-width="1"><path d="M24 18Q7 19 12 10Q14 5 21 10Q16-3 25 2Q32 3 29 10Q41 3 40 13Q41 20 29 19Q38 28 27 30Q19 29 24 18Z" fill="url(#petal)"/><circle cx="25" cy="15" r="5.3" fill="url(#gold)"/><circle cx="23.5" cy="13.5" r="1.4" fill="#fff4bd"/></g>'
	else:
		body='<path d="M19 10 14 3 33 3 29 10 30 16 36 22Q45 34 35 41Q23 46 10 40Q1 34 10 22L18 16Z" fill="url(#leather)" stroke="#45281a" stroke-width="2"/><path d="M18 12Q24 15 31 12M17 16Q24 19 32 16M24 17 17 21M25 17 32 23" fill="none" stroke="#f5d18a" stroke-width="2.2" stroke-linecap="round"/><path d="M12 30Q12 22 19 23M14 36Q25 41 35 35" fill="none" stroke="#f4c586" stroke-opacity=".65" stroke-width="1.6" stroke-linecap="round"/>'
	var pointer:="<path d='M1 1 1 15 5 11 9 16 12 13 8 8 14 8Z' fill='#fff2c6' stroke='#392a22' stroke-width='1.2'/>" if cursor else ""
	var shift:="translate(10 7) scale(.76)" if cursor else "translate(1 1) scale(.96)"
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="0 0 44 44"><defs><linearGradient id="leather" x2="1" y2="1"><stop stop-color="#ecc18a"/><stop offset=".55" stop-color="#a96b35"/><stop offset="1" stop-color="#60361e"/></linearGradient><linearGradient id="petal"><stop stop-color="#fff4bb"/><stop offset=".6" stop-color="#f4c45b"/><stop offset="1" stop-color="#df8551"/></linearGradient><linearGradient id="leaf"><stop stop-color="#b0d781"/><stop offset="1" stop-color="#46743e"/></linearGradient><radialGradient id="gold"><stop stop-color="#fff09a"/><stop offset="1" stop-color="#c97d30"/></radialGradient></defs><g transform="%s">%s</g>%s</svg>'%[shift,body,pointer]
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK: return null
	var texture:=ImageTexture.create_from_image(image)
	textures[key]=texture
	return texture
