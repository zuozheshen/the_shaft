"""Build the four walls, overhead fittings and passenger trim. Run from this folder."""
from fabric import *
from press import print_run


def corners(x,y,z,w,h,r=.009,c=zinc):
    for sx in (-.5,.5):
        for sy in (-.5,.5):
            bolt(x+w*sx,y+h*sy,z,r,c)


def ceiling():
    work('Canopy',pitch=90,pos=(0,2.496,0))
    # Recessed return grille and spring clips beside the original title.
    x,y = -.55,-.555
    box(x,y,.012,.626,.483,.022,rubber)
    frame(x,y,.031,.65,.51,.034,.038,ivory)
    frame(x,y,.042,.586,.446,.012,.02,steel)
    for i in range(13):
        box(x,y-.192+i*.032,.05,.554,.013,.036,old,tilt=-27)
    box(x,y,.06,.012,.424,.025,zinc)
    corners(x,y,.05,.614,.478)
    # Twin linear lamps in folded trough. The reflector is open toward -Y in world space.
    x,y=.49,-.414
    box(x,y,.02,.385,1.57,.04,graphite)
    pressing(x,y,.028,.354,1.534,.036,old)
    frame(x,y,.075,.342,1.48,.026,.055,steel)
    box(x,y,.078,.292,1.432,.032,'cec9ac')
    for s in [-1,1]:
        a=x+s*.07
        for end in [-1,1]:
            box(a,y+end*.662,.119,.093,.072,.073,graphite)
            box(a,y+end*.631,.12,.066,.044,.067,ivory)
        rod((a,y-.61,.124),(a,y+.61,.124),.025,'eaeaDC' if s==1 else '847E66',16,True)
        for k in [-1,1]:
            rod((a,y+k*.613,.124),(a,y+k*.582,.124),.028,steel)
    for y1 in [-1.05,-.78,-.07,.213]:
        for x1 in [x-.158,x+.158]:
            rod((x1,y1,.092),(x1,y1,.162),.006,graphite)
        rod((x-.16,y1,.161),(x+.16,y1,.161),.006,graphite)
    for x1 in (-1.108,.87,.937):
        box(x1,-1.4,.047,.075,.103,.082,graphite)
    for xx in (.87,.937,-1.107):
        rod((xx,-1.668,.048),(xx,1.65,.048),.022,graphite if xx==.87 else steel)
        for yy in (-1.36,-.85,-.12,.46,1.23):
            box(xx,yy,.041,.081,.032,.025,graphite)
            rod((xx,yy-.015,.048),(xx,yy+.015,.048),.027,zinc)
    box(.894,.078,.051,.238,.273,.1,graphite)
    pressing(.894,.078,.099,.249,.281,.017,steel)
    corners(.894,.078,.115,.202,.234)
    rod((.655,.08,.058),(.79,.08,.058),.017,steel)
    # Dressed joints at the periphery. No shadows onto the operator from inside the luminaire.
    for x1 in (-1.54,1.54):
        box(x1,0,.056,.14,3.29,.107,graphite)
        box(x1,0,.113,.168,3.29,.018,steel)
    for y1 in (-1.46,1.46):
        box(0,y1,.038,2.93,.092,.069,graphite)
        box(0,y1,.077,2.93,.119,.018,steel)
        for x1 in (-1.39,-.81,-.29,.31,.8,1.39):
            bolt(x1,y1,.087)
    for xx in (-1.16,-.02,1.14):
        for yy in (-1.13,.43):
            corners(xx,yy,.003,.075,.072,.007)


def services(yaw):
    work('Trunking',yaw)
    if yaw==0:
        return
    # Folded perimeter rail and structural uprights, with no continuous colour band.
    box(0,2.413,-1.608,3.288,.155,.125,'4a4540')
    box(0,2.34,-1.529,3.252,.017,.067,steel)
    for x in (-1.595,1.595):
        box(x,1.18,-1.637,.114,2.36,.109,'555250')
        box(x,1.18,-1.574,.104,2.36,.019,'696461')
        for y in (.54,1.12,1.72,2.264):
            bolt(x,y,-1.564,.009,steel)
    if yaw==90:
        for j in range(2):
            y=2.206+j*.062
            rod((-1.562,y,-1.609),(1.562,y,-1.609),.02 if j else .012,steel if j else rubber)
        for x in (-1.412,-.52,.37,1.425):
            box(x,2.234,-1.641,.046,.165,.076,graphite)
            box(x,2.234,-1.585,.031,.163,.015,zinc)
            bolt(x,2.305,-1.576,.006)
            bolt(x,2.166,-1.576,.006)


def riser(x,z,bottom,top,r,c,clips,wall=-1.679):
    # Saddle straps actually bridge the clearance between conduit and skin.
    rod((x,bottom,z),(x,top,z),r,c,16)
    for y in clips:
        box(x,y,(z+wall)*.5,r*3.6,.04,z-wall,graphite)
        rod((x,y-.019,z),(x,y+.019,z),r+.005,steel,16)
        for sign in (-1,1):
            bolt(x+sign*r*1.48,y,z,.006,steel)
    for y in (bottom+.023,top-.023):
        rod((x,y-.021,z),(x,y+.021,z),r+.007,graphite,12)


def front():
    work('Console')
    # Original aperture, black rubber gasket, burnished inner lip.
    frame(0,1.836,-1.382,1.386,1.054,.021,.027,rubber)
    frame(0,1.836,-1.37,1.396,1.064,.006,.011,('847c70',METAL))
    for s in (-1,1):
        x=s*.819
        for y in (1.362,2.362):
            bolt(x+s*.039,y,-1.388,.011,'908778')
        # Service pulls with round stand-offs, steel ferrules and a bent return.
        for k in (-1,1):
            y=1.838+k*.219
            rod((x,y,-1.393),(x,y,-1.375),.04,graphite,20)
            rod((x,y,-1.376),(x,y,-1.344),.024,steel,16)
            cable([(x,y,-1.348),(x,y,-1.308),(x,y-k*.007,-1.291),
                   (x,y-k*.025,-1.283),(x,y-k*.061,-1.283)],.014,('8c887e',METAL))
        rod((x,1.662,-1.283),(x,2.014,-1.283),.019,('322c26',RUBBER),16)
        pressing(s*.806,1.231,-1.462,.677,.095,.019,'403c39')
        for xp in (.49,1.11):
            bolt(s*xp,1.231,-1.442,.008,steel)
    for i in range(15):
        box(.592+i*.031,1.231,-1.441,.011,.055,.006,black)
    # One side carries the old motor supply. The replacement signal loom hangs
    # from the other side of the cabinet and terminates behind the desk.
    riser(-1.366,-1.58,1.115,2.474,.042,('70675d',METAL),[1.326,2.261])
    riser(-1.288,-1.58,1.115,2.474,.019,'373331',[1.71,2.261])
    for i in range(3):
        x=1.265+i*.037
        cable([(1.187,2.163-i*.036,-1.612),(x-.036,2.158-i*.034,-1.607),
               (x,2.103-i*.034,-1.592),(x+.027,1.986-i*.034,-1.562),
               (x+.021,1.668,-1.548),(x-.026,1.223,-1.591),(x-.032,1.04,-1.616)],
              [.011,.016,.009][i],(['282421','393837','594336'][i],RUBBER))
    for yy,xx in [(1.676,1.32),(1.247,1.283)]:
        box(xx,yy,-1.613,.193,.032,.143,graphite)
        box(xx,yy,-1.525,.193,.028,.042,'797269')
        for s in (-1,1):
            bolt(xx+s*.081,yy,-1.502,.007)
    # Two cheeks capture the ends of the tilted worktop.
    for s in (-1,1):
        pressing(s*1.326,.977,-1.44,.041,.315,.198,'514a46',corner=.009)
        bolt(s*1.326,.92,-1.24,.009)
    box(0,.767,-1.239,2.581,.054,.033,graphite)
    box(0,.783,-1.218,2.581,.006,.011,steel)


def archive():
    work('Archive',90)
    # The frame belongs to the terminal; two folded feet carry its weight.
    for s in (-1,1):
        xx=s*1.122
        pressing(xx,1.505,-1.547,.099,1.216,.033,'827969',corner=.008)
        for yy in (.953,2.046):
            bolt(xx,yy,-1.513,.009,steel)
        for i in range(10):
            box(xx,1.011+i*.02,-1.511,.061,.008,.009,'282521',tilt=-17)
        x=s*.946
        box(x,.307,-1.587,.113,.613,.176,graphite)
        box(x,.458,-1.49,.206,.227,.027,'67625c')
        corners(x,.467,-1.475,.152,.133,.008)
        box(x,.522,-1.439,.142,.029,.238,steel)
    pressing(0,2.137,-1.56,2.37,.054,.067,'706858')
    box(0,.486,-1.452,2.417,.041,.338,'59564d')
    box(0,.461,-1.28,2.423,.056,.016,'797467')
    # Sunken switch surrounds and the turned front edge of the instrument shelf.
    for x in (-.612,-.170,.3825):
        pressing(x,.789,-1.542,.146,.083,.012,'312f2d')
        frame(x,.789,-1.529,.139,.078,.006,.005,'928b7c')
    for x in (-1.059,1.059):
        for y in (.637,.847):
            bolt(x,y,-1.53,.008)
    pressing(0,.554,-1.537,2.292,.033,.027,'777269',corner=.005)
    # Folded buff work copy caught beneath a spring clip, no typeset placard.
    pressing(1.116,1.559,-1.513,.069,.026,.028,rubber)
    box(1.145,1.473,-1.479,.134,.186,.003,('aea17a',PAPER),angle=4)
    box(1.12,1.553,-1.47,.063,.026,.015,steel,angle=4)
    for i in range(3):
        box(1.134,1.508-i*.021,-1.477,.068+i*.008,.003,.001,'726850',angle=4)
    riser(-1.416,-1.612,.05,2.351,.029,'655d56',[.77,1.386,2.086])
    for i in range(2):
        cable([(1.401+i*.034,2.203,-1.607),(1.404+i*.032,2.035,-1.616),
               (1.333+i*.052,1.879,-1.605),(1.217+i*.042,1.821,-1.611),
               (1.121,1.821,-1.61)],.013 if i else .008,rubber)


def route():
    work('Routing',-90)
    # Cast handset cradle, rubber isolator against steel, cable gland through the top.
    x=-1.153
    pressing(x,1.49,-1.692,.329,.682,.045,'413831')
    pressing(x,1.49,-1.651,.311,.655,.158,'645952',.015,.032)
    pressing(x,1.49,-1.498,.305,.637,.009,rubber,.003,.022)
    pressing(x,1.49,-1.493,.307,.635,.034,'796b58',.01,.019)
    corners(x,1.49,-1.457,.252,.585,.007)
    for j in range(6):
        box(x,1.739+j*.009,-1.457,.137,.004,.006,'322c29')
    riser(x,-1.599,1.786,2.365,.017,'57534e',[2.105])
    rod((x,1.794,-1.599),(x,1.855,-1.599),.033,steel,8)
    rod((-1.282,1.124,-1.508),(-1.282,1.217,-1.508),.023,rubber,12)
    # The original high-voltage transfer sits on the electrical access cover.
    pressing(1.189,1.258,-1.686,.671,1.259,.036,graphite,corner=.012)
    pressing(1.189,1.258,-1.656,.65,1.233,.025,'787779',.007,.012)
    for y in (.804,1.698):
        rod((1.518,y-.072,-1.622),(1.518,y+.072,-1.622),.021,steel,12)
        for dy in (-.035,.035):
            box(1.475,y+dy,-1.626,.089,.059,.012,'635f59')
            bolt(1.453,y+dy,-1.617,.008)
    for i in range(5):
        pressing(1.189,1.617+i*.036,-1.635,.328,.019,.019,'474644')
        box(1.189,1.612+i*.036,-1.615,.313,.009,.003,black)
    rod((.936,1.261,-1.636),(.936,1.261,-1.596),.029,steel,20)
    box(.936,1.261,-1.594,.007,.036,.006,black,angle=-32)


def rear():
    work('Landing',180)
    # Separate reveals, overlapping runners and one replacement door leaf.
    for s in [-1,1]:
        x=s*.468
        box(s*1.308,1.21,-1.681,.755,2.443,.044,'837e72' if s<0 else '74716a')
        box(s*1.064,1.162,-1.618,.068,2.323,.116,graphite)
        box(s*.997,1.162,-1.555,.092,2.323,.219,'68625e')
        box(s*1.04,1.162,-1.448,.012,2.323,.026,steel)
        box(s*.943,1.108,-1.533,.047,2.216,.148,black)
        leaf = '918976' if s<0 else '777574'
        for yy,h in [(.555,1.11),(2.103,.279)]:
            box(x,yy,-1.589,.919,h,.07,leaf)
        for a in [-1,1]:
            box(x+a*.38,1.537,-1.589,.159,.855,.07,leaf)
        box(s*.019,1.122,-1.55,.032,2.244,.034,rubber)
        box(s*.046,1.122,-1.541,.027,2.244,.021,'827b6c')
        # A continuous steel blank laps all four sides of the opening.
        # The shallow pressings are proud of the sheet but behind the seal.
        insert = ('75797a' if s<0 else '696f73', PRESSED)
        box(x,1.537,-1.585,.651,.907,.041,insert)
        for rib in (-.163,0,.163):
            pressing(x+rib,1.537,-1.566,.073,.683,.016,insert,.010,.036)
        frame(x,1.537,-1.546,.660,.924,.04,.04,rubber)
        frame(x,1.537,-1.535,.695,.959,.025,.041,'6e6b66')
        frame(x,1.537,-1.526,.713,.979,.012,.025,leaf)
        for yy in [1.12,1.536,1.954]:
            for k in (-1,1):
                bolt(x+k*.331,yy,-1.511,.006,steel)
        # Returned tubular guard carries into welded bosses on both sides.
        for k in (-1,1):
            xx=x+k*.342
            pressing(xx,1.317,-1.527,.063,.146,.034,leaf)
            for dy in (-.045,.045):
                bolt(xx,1.317+dy,-1.491,.008)
            rod((xx,1.317,-1.497),(xx,1.317,-1.455),.027,steel,12)
        rod((x-.346,1.317,-1.45),(x+.346,1.317,-1.45),.021,('9a9284',METAL),24)
        pressing(x,.493,-1.557,.786,.628,.022,'68635b' if s<0 else '666262',.004,.012)
        corners(x,.493,-1.533,.738,.587,.008,steel)
    box(0,1.12,-1.636,.102,2.25,.03,rubber)
    box(0,2.291,-1.573,2.172,.256,.238,'373436')
    pressing(0,2.321,-1.468,2.157,.156,.028,'675e53',corner=.008)
    box(0,2.215,-1.466,2.097,.033,.11,'252225')
    for x in (-.993,-.195,.994):
        bolt(x,2.317,-1.437)
    # Repainted inspection panel on one end, a bypass supply line on the other.
    pressing(-1.315,1.528,-1.664,.36,.684,.066,'4d4742')
    pressing(-1.315,1.528,-1.606,.355,.687,.023,'6b6051')
    corners(-1.315,1.528,-1.581,.309,.628,.007,steel)
    for j in range(2):
        x=-1.41+j*.065
        riser(x,-1.614,1.85,2.391,.018,'66625b',[2.11])
        riser(x,-1.614,.024,1.201,.018,rubber,[.735,1.09])
    rod((-1.222,1.534,-1.587),(-1.222,1.534,-1.557),.025,steel,16)
    box(-1.222,1.534,-1.555,.009,.03,.006,rubber)
    riser(1.335,-1.547,.03,2.39,.058,('645e56',METAL),[.8,1.768,2.203],wall=-1.66)
    for yy in [1.113,1.172]:
        rod((1.335,yy-.026,-1.547),(1.335,yy+.026,-1.547),.101,('685644',METAL),16)
    for k in range(6):
        a=k*pi/3
        x=1.335+.082*cos(a)
        z=-1.547+.082*sin(a)
        rod((x,1.07,z),(x,1.221,z),.012,graphite,6)


def passenger():
    # One pair of later brushed-metal panels, hung on the existing door animation.
    for side,name in [(-1,'Port'),(1,'Starboard')]:
        work(name)
        box(0,0,.044,1.012,2.287,.006,'97938a' if side<0 else '898686')
        for sx in (-1,1):
            box(.488*sx,0,.06,.036,2.308,.023,graphite)
            box(.455*sx,0,.06,.021,2.308,.018,'78746a')
        # Recessed vertical glazing and a low impact plate, no warning banner.
        x=-side*.108
        pressing(x,.439,.046,.343,1.121,.017,graphite,corner=.048)
        pressing(x,.439,.06,.308,1.087,.014,'242426',corner=.043)
        pressing(x,.439,.072,.274,1.049,.011,'34373a',corner=.038)
        for i in range(4):
            box(x-.098+i*.065,.435,.083,.01,1.027,.007,'5b5855')
        box(0,-.965,.053,.867,.364,.014,'5e5d5a')
        corners(0,-.965,.061,.814,.308,.01)
    work('Jambs')
    for s in (-1,1):
        box(1.248*s,1.26,.127,.423,2.505,.041,'77746c')
        box(1.051*s,1.202,.164,.051,2.4,.065,steel)
        box(1.403*s,1.232,.161,.068,2.465,.063,'504d46')
        box(1.232*s,1.505,.18,.174,1.447,.044,'4b4b4a')
        for i in range(7):
            box(1.232*s,1.059+i*.041,.201,.132,.02,.021,black,tilt=20)
        box(1.232*s,1.842,.215,.067,.637,.047,'afa78f' if s>0 else '726d62',light=True)
    for i in range(4):
        box(0,.052,.008+i*.051,2.033,.014,.023,steel)
    export('passenger_cladding.glb')


def hall():
    # The waiting-room fittings stay with the backdrop, outside the door travel.
    work('Concourse')
    for s in (-1,1):
        x=s*1.742-.222
        box(x,.575,-3.074,2.296,1.15,.024,'65605c')
        for i in range(9):
            xx=x+i*.254-1.016
            for j in range(4):
                tint=['827976','77716b','7b7164','79716b'][(i*3+j)%4]
                box(xx,.135+j*.274,-3.053,.246,.266,.025,tint)
        box(x,1.186,-3.046,2.311,.117,.078,'534640')
        box(x,1.294,-3.043,2.32,.047,.066,'847264')
        box(x,.068,-3.028,2.326,.13,.074,graphite)
    box(-.214,2.055,-3.024,1.147,.109,.11,'484141')
    box(-.214,2.032,-2.949,.83,.055,.047,'f2e7c4',light=True)
    box(-.219,.02,-2.981,1.116,.024,.164,steel)
    for yy in (2.427,2.524):
        box(0,yy,-3.0,6.77,.057,.086,graphite)
    for x in (-1.87,-.89,.45,1.929):
        box(x,2.461,-2.94,.059,.209,.07,steel)
    for z in (-.92,-2.12):
        box(0,2.525,z,2.223,.118,.299,graphite)
        box(0,2.45,z,2.061,.039,.177,'c5bfb3',light=True)
    for x in (-.91,.48):
        box(x,1.889,-3.017,.045,1.076,.057,steel)
        box(x,1.481,-2.97,.059,.081,.062,graphite)
    export('waiting_hall.glb')


if __name__=='__main__':
    ceiling()
    for yaw in (0,90,-90,180):
        services(yaw)
    front()
    archive()
    route()
    rear()
    print_run()
    export('duty_station.glb')
    passenger()
    hall()
