import Cocoa

struct ClockSettings: Codable {
    var weekday = "", month = "", day = "", year = ""
    var hour = "", minute = "", second = "", ampm = false, tenths = false
    var week = true, yearProgress = true, dayProgress = false
    var font = "HelveticaNeue-Light"
}
private var formats = [String: DateFormatter]()
func fmt(_ pattern:String,_ date:Date,_ cal:Calendar)->String {
    let key = pattern + "|" + cal.timeZone.identifier + "|" + String(describing:cal.identifier)
    if let f = formats[key] { return f.string(from:date) }
    let f = DateFormatter()
    f.locale = .current
    f.calendar = cal
    f.timeZone = cal.timeZone
    f.dateFormat = pattern
    formats[key] = f
    return f.string(from:date)
}
func progress(_ span:DateInterval, _ d:Date)->Double {
    min(1,max(0,d.timeIntervalSince(span.start)/span.duration))
}
func display(_ s:ClockSettings,_ d:Date,_ cal:Calendar,_ compact:Bool)->(String,Date?) {
    var next:Date?
    func due(_ boundary:Date) { if next == nil || boundary < next! {next = boundary} }
    let dateParts = [s.weekday,s.month,s.day,s.year].filter{!$0.isEmpty}
    var chunks = dateParts.map{fmt($0,d,cal)}
    let fields = [s.hour,s.minute,s.second].filter{!$0.isEmpty}
    if !fields.isEmpty {
        var pattern = fields.joined(separator:":")
        if s.tenths {pattern += ".S"}
        if s.ampm {pattern += " a"}
        chunks.append(fmt(pattern,d,cal))
        if s.tenths || !s.second.isEmpty {
            let scale:Double = s.tenths ? 10 : 1
            due(Date(timeIntervalSinceReferenceDate:(floor(d.timeIntervalSinceReferenceDate*scale)+1)/scale))
        } else if let interval = cal.dateInterval(of:s.minute.isEmpty ? .hour : .minute,for:d) {due(interval.end)}
    }
    if !dateParts.isEmpty || s.week { if let end = cal.dateInterval(of:.day,for:d)?.end { due(end) } }
    if s.week {
        let n = cal.component(.weekOfYear,from:d)
        chunks.append(compact ? String(format:"W%02d",n) : "Week: \(n)")
    }
    for (on,unit,label) in [(s.yearProgress,Calendar.Component.year,"Year"),(s.dayProgress,.day,"Day")] {
        guard on,let span = cal.dateInterval(of:unit,for:d) else {continue}
        let pct = min(99,Int(progress(span,d)*100))
        let prefix = compact ? (unit == .year ? "" : "D ") : label + ": "
        chunks.append(prefix + "\(pct)%")
        due(span.start.addingTimeInterval(span.duration*Double(pct+1)/100))
    }
    return (chunks.isEmpty ? "SubClock" : chunks.joined(separator:compact ? "  ·  " : " "),next)
}

// A static snapshot rebuilt when the menu opens. Columns run top to bottom.
final class Almanac:NSView {
    var instant = Date()
    override var isFlipped:Bool {true}
    override func draw(_ dirtyRect:NSRect) {
        let cal = Calendar.current, d = instant
        guard let year = cal.dateInterval(of:.year,for:d),let day = cal.dateInterval(of:.day,for:d),let week = cal.dateInterval(of:.weekOfYear,for:d),let ordinal = cal.ordinality(of:.day,in:.year,for:d),let count = cal.range(of:.day,in:.year,for:d)?.count else {return}
        let ink = NSColor(white:0.96,alpha:1), muted = NSColor(white:0.70,alpha:1)
        let mint = NSColor(srgbRed:0.64,green:0.96,blue:0.75,alpha:1)
        let today = NSColor(srgbRed:1,green:0.47,blue:0.28,alpha:1)
        func box(_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ height:CGFloat,_ color:NSColor,_ radius:CGFloat=1){
            color.setFill()
            NSBezierPath(roundedRect:NSRect(x:x,y:y,width:width,height:height),xRadius:radius,yRadius:radius).fill()
        }
        func text(_ str:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ color:NSColor,_ right:Bool=false,_ large:Bool=false){
            let font:NSFont = large ? .monospacedDigitSystemFont(ofSize:size,weight:.medium) : .monospacedSystemFont(ofSize:size,weight:.medium)
            let line = NSAttributedString(string:str,attributes:[.font:font,.foregroundColor:color])
            line.draw(at:NSPoint(x:right ? x-line.size().width : x,y:y))
        }
        box(5,3,350,209,NSColor(srgbRed:0.067,green:0.082,blue:0.092,alpha:1),12)
        text(fmt("EEE, MMM d",d,cal).uppercased(),20,17,11,ink)
        text("DAY \(ordinal) / \(count)",340,17,11,today,true)
        text(String(format:"%.2f%%",floor(progress(year,d)*10000)/100),18,31,34,mint,false,true)
        text(fmt("yyyy",d,cal),340,38,16,ink,true)
        let remaining = count-ordinal
        text(remaining == 0 ? "LAST DAY" : "\(remaining) FULL DAY\(remaining == 1 ? "" : "S") LEFT",340,59,10,muted,true)
        for n in 0..<count {
            let x = 21+CGFloat(n/7)*6, y = 86+CGFloat(n%7)*7
            let active = n == ordinal-1
            box(x,y,active ? 5:4,active ? 6:5,active ? today : n < ordinal ? mint : NSColor(white:0.27,alpha:1))
        }
        for (label,span,y) in [("WEEK",week,CGFloat(151)),("DAY",day,CGFloat(178))] {
            let ratio = progress(span,d)
            text(label,20,y,11,muted)
            box(68,y+5,211,4,NSColor(white:0.25,alpha:1),2)
            if ratio>0 {box(68,y+5,211*ratio,4,ink,2)}
            text(String(format:"%.1f%%",floor(ratio*1000)/10),340,y,11,ink,true)
        }
    }
}

final class AppDelegate:NSObject, NSApplicationDelegate,NSMenuDelegate {
    let defaults = UserDefaults.standard
    var settings = ClockSettings()
    var compact:Bool {defaults.object(forKey:"compact") as? Bool ?? true}
    var item:NSStatusItem!
    var timer:Timer?
    var sleeping = false
    var menu = NSMenu()
    func applicationDidFinishLaunching(_ notification:Notification) {
        if let data = defaults.data(forKey:"settings"),let saved = try? JSONDecoder().decode(ClockSettings.self,from:data) {settings=saved}
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        item.menu = menu
        item.button?.toolTip = "SubClock · Year, week and day"
        menu.delegate = self
        applyFont()
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification,NSWorkspace.willSleepNotification] {
            workspace.addObserver(self,selector:#selector(suspendClock),name:name,object:nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification,NSWorkspace.didWakeNotification] {
            workspace.addObserver(self,selector:#selector(resumeClock),name:name,object:nil)
        }
        for name in [NSNotification.Name.NSSystemTimeZoneDidChange,NSLocale.currentLocaleDidChangeNotification,NSNotification.Name.NSSystemClockDidChange,NSNotification.Name.NSCalendarDayChanged] {
            NotificationCenter.default.addObserver(self,selector:#selector(recalculate),name:name,object:nil)
        }
        refresh()
        if CommandLine.arguments.contains("--smoke-test") {
            let board = Almanac(frame:NSRect(x:0,y:0,width:360,height:215))
            let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:720,pixelsHigh:430,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
            let t=NSAffineTransform();t.translateX(by:0,yBy:430);t.scaleX(by:2,yBy:-2);t.concat()
            board.draw(board.bounds)
            NSGraphicsContext.restoreGraphicsState()
            precondition(rep.representation(using:.png,properties:[:])!.count>1000)
            rebuildMenu()
            precondition(menu.items.count >= 6 && menu.items.first?.view != nil && !(item.button?.title.isEmpty ?? true))
            print("Menu, dashboard and status title ready")
            NSApp.terminate(nil)
        }
    }
    @objc func suspendClock(){sleeping=true; timer?.invalidate();timer=nil}
    @objc func resumeClock(){sleeping=false;recalculate()}
    @objc func recalculate(){formats.removeAll();refresh()}
    @objc func refresh(){
        timer?.invalidate();timer=nil
        guard !sleeping else {return}
        let now=Date(), (title,next)=display(settings,now,.current,compact)
        if item.button?.title != title {item.button?.title=title}
        if let next {
            let t=Timer(fire:next.addingTimeInterval(0.002),interval:0,repeats:false){[weak self] _ in self?.refresh()}
            t.tolerance=min(0.25,max(0,next.timeIntervalSince(now)*0.025))
            RunLoop.main.add(t,forMode:.common)
            timer=t
        }
    }
    func menuNeedsUpdate(_ sender:NSMenu) {rebuildMenu()}
    @objc func style(){defaults.set(!compact,forKey:"compact");refresh()}
    @objc func copyDate(_ sender:NSMenuItem){
        guard let value=sender.representedObject as? String else{return}
        let pb=NSPasteboard.general;pb.clearContents();pb.setString(value,forType:.string)
    }
    func save(){defaults.set(try? JSONEncoder().encode(settings),forKey:"settings");applyFont();refresh()}
    func applyFont(){ item.button?.font=NSFont(name:settings.font,size:13) ?? .monospacedDigitSystemFont(ofSize:13,weight:.medium) }
    func rebuildMenu(){
        self.menu.removeAllItems()
        let d=Date(), cal=Calendar.current
        let board=Almanac(frame:NSRect(x:0,y:0,width:360,height:215))
        board.instant=d
        let cover=NSMenuItem()
        cover.view=board
        self.menu.addItem(cover)
        let dayText=fmt("EEEE, MMMM d, yyyy",d,cal)
        board.setAccessibilityElement(true)
        board.setAccessibilityLabel(dayText+" · "+display(settings,d,cal,false).0)
        let copy=NSMenuItem(title:"Copy",action:nil,keyEquivalent:"")
        let formats=NSMenu()
        let iso=ISO8601DateFormatter()
        iso.timeZone=cal.timeZone
        for value in [String(iso.string(from:d).prefix(10)),dayText,iso.string(from:d),display(settings,d,cal,compact).0] {
            let r=formats.addItem(withTitle:value,action:#selector(copyDate(_:)),keyEquivalent:"")
            r.target=self;r.representedObject=value
        }
        copy.submenu=formats;self.menu.addItem(copy)
        let short=self.menu.addItem(withTitle:"Compact display",action:#selector(style),keyEquivalent:"")
        short.target=self;short.state=compact ? .on:.off
        let customize=self.menu.addItem(withTitle:"Customize menu bar…",action:nil,keyEquivalent:"")
        let menu=NSMenu()
        customize.submenu=menu
        func choices(_ name: String, _ key: String, _ current: String, _ values: [(String,String)]) {
            let parent = NSMenuItem(title: name, action: nil, keyEquivalent: ""), sub = NSMenu()
            for (label, value) in values {
                let entry = NSMenuItem(title: label, action: #selector(selectOption(_:)), keyEquivalent: "")
                entry.target = self; entry.representedObject = [key, value]; entry.state = current == value ? .on : .off; sub.addItem(entry)
            }
            parent.submenu = sub; menu.addItem(parent)
        }
        let off = ("Off", "")
        choices("Weekday", "weekday", settings.weekday, [off,("Sun", "EEE"),("Sunday", "EEEE")])
        choices("Month", "month", settings.month, [off,("Jan", "MMM"),("January", "MMMM"),("01", "MM")])
        choices("Day", "day", settings.day, [off,("1", "d"),("01", "dd")])
        choices("Year", "year", settings.year, [off,("2026", "yyyy"),("26", "yy")])
        choices("Hour", "hour", settings.hour, [off,("12-hour", "h"),("24-hour", "HH")])
        choices("Minute", "minute", settings.minute, [off,("1", "m"),("01", "mm")])
        choices("Second", "second", settings.second, [off,("1", "s"),("01", "ss")])
        for (label, key, value) in [("Tenths of a second", "tenths", settings.tenths),("AM / PM", "ampm", settings.ampm),("Week number", "week", settings.week),("Year progress", "yearProgress", settings.yearProgress),("Day progress", "dayProgress", settings.dayProgress)] {
            let entry = NSMenuItem(title: label, action: #selector(selectOption(_:)), keyEquivalent: "")
            entry.target = self; entry.representedObject = [key, value ? "false" : "true"]; entry.state = value ? .on : .off; menu.addItem(entry)
        }
        menu.addItem(.separator())
        choices("Typeface", "font", settings.font, [("Helvetica Neue Light", "HelveticaNeue-Light"),("Helvetica Neue", "HelveticaNeue"),("Helvetica Neue Bold", "HelveticaNeue-Bold"),("Helvetica Neue UltraLight", "HelveticaNeue-UltraLight"),("Andale Mono", "AndaleMono"),("Courier", "Courier"),("Monaco", "Monaco"),("Menlo", "Menlo-Regular"),("PT Mono", "PTMono-Regular")])
        self.menu.addItem(.separator())
        let quit=self.menu.addItem(withTitle:"Quit SubClock Native",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        quit.target=NSApp
    }
    @objc func selectOption(_ sender: NSMenuItem) {
        guard let option = sender.representedObject as? [String], option.count == 2 else { return }
        let value = option[1]
        switch option[0] {
        case "weekday": settings.weekday = value
        case "month": settings.month = value
        case "day": settings.day = value
        case "year": settings.year = value
        case "hour": settings.hour = value
        case "minute": settings.minute = value
        case "second": settings.second = value
        case "font": settings.font = value
        case "tenths": settings.tenths = value == "true"
        case "ampm": settings.ampm = value == "true"
        case "week": settings.week = value == "true"
        case "yearProgress": settings.yearProgress = value == "true"
        case "dayProgress": settings.dayProgress = value == "true"
        default: return
        }; save()
    }
}
if CommandLine.arguments.contains("--self-test") {
    var c=Calendar(identifier:.gregorian);c.timeZone=TimeZone(secondsFromGMT:0)!
    func date(_ y:Int,_ m:Int,_ d:Int,_ h:Int=0)->Date{c.date(from:DateComponents(year:y,month:m,day:d,hour:h))!}
    var s=ClockSettings()
    let d=date(2026,12,27,18)
    precondition(display(s,d,c,true).1 == date(2026,12,28))
    s.week=false
    precondition(display(s,date(2024,7,2),c,false).0 == "Year: 50%")
    precondition(display(s,date(2024,12,31,23),c,false).1 == date(2025,1,1))
    precondition(display(s,date(2025,1,1),c,false).0 == "Year: 0%")
    s.yearProgress=false
    precondition(display(s,d,c,true).1==nil)
    s.hour="HH";s.minute="mm"
    precondition(display(s,d,c,true).1==d.addingTimeInterval(60))
    s.second="ss"
    precondition(display(s,d,c,true).0=="18:00:00")
    precondition(display(s,d,c,true).1==d.addingTimeInterval(1))
    s.tenths=true
    precondition(abs(display(s,d,c,true).1!.timeIntervalSince(d)-0.1)<0.00001)
    c.timeZone=TimeZone(identifier:"America/Los_Angeles")!
    for (month,day,hours) in [(3,8,23),(11,1,25)] {
        let start=date(2026,month,day)
        let length=c.dateInterval(of:.day,for:start)!.duration
        precondition(length==Double(hours)*3600)
        var v=ClockSettings();v.week=false;v.yearProgress=false;v.dayProgress=true
        precondition(display(v,start.addingTimeInterval(length/2),c,true).0=="D 50%")
    }
    let data=try! JSONEncoder().encode(s)
    let decoded=try! JSONDecoder().decode(ClockSettings.self,from:data)
    precondition(decoded.tenths)
    print("Passed calendar, DST, rollover, timer cadence, clock and preferences")
} else {
    let app=NSApplication.shared
    let delegate=AppDelegate();app.delegate=delegate
    app.setActivationPolicy(.accessory);app.run()
}
