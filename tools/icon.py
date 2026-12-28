import cairocffi as ca, math
from PIL import Image
S=512; s=ca.ImageSurface(ca.FORMAT_ARGB32,S,S); c=ca.Context(s)
g=ca.LinearGradient(0,0,0,S); g.add_color_stop_rgb(0,.98,.55,.24); g.add_color_stop_rgb(1,.78,.2,.33); c.set_source(g); c.paint()
c.set_line_width(46); c.set_line_cap(1)
cx,cy,r=256,300,150
c.set_source_rgba(1,1,1,.38); c.arc(cx,cy,r,math.pi*.98,math.pi*2.02); c.stroke()
c.set_source_rgb(1,1,1); c.arc(cx,cy,r,math.pi*.98,math.pi*1.72); c.stroke()
a=math.pi*1.72; c.set_line_width(30); c.move_to(cx,cy); c.line_to(cx+92*math.cos(a),cy+92*math.sin(a)); c.stroke(); c.arc(cx,cy,34,0,7); c.fill()
s.write_to_png('/tmp/l.png'); Image.open('/tmp/l.png').convert('RGBA').resize((128,128),Image.LANCZOS).save('icon.tga')
