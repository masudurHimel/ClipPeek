import Foundation
import CryptoKit
var n=0; func ck(_ c:Bool,_ m:String){ n+=1; print(c ? "ok  ":"FAIL",m); if !c {exit(1)} }
let f=URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent("h-\(UUID()).enc"); let k=SymmetricKey(size:.bits256)
var h=HistoryStore(file:f,key:k)
ck(h.items.isEmpty,"starts empty"); h.add("SECRET-marker"); h.add("  \n"); h.add("বাংলা 🎉"); 
ck(h.items==["বাংলা 🎉","SECRET-marker"],"order, blanks skipped"); h.add("SECRET-marker"); ck(h.items==["SECRET-marker","বাংলা 🎉"],"duplicate moves to top")
let raw=try! Data(contentsOf:f); ck(raw.range(of:Data("SECRET".utf8))==nil,"no plaintext on disk")
ck((try! FileManager.default.attributesOfItem(atPath:f.path)[.posixPermissions] as! NSNumber).intValue==0o600,"mode 600")
ck(HistoryStore(file:f,key:k).items==h.items,"reload"); ck(HistoryStore(file:f,key:SymmetricKey(size:.bits256)).items.isEmpty,"wrong key rejected")
var bad=raw; bad[bad.count/2]^=1; try! bad.write(to:f); ck(HistoryStore(file:f,key:k).items.isEmpty,"tampering rejected")
for i in 0..<100{h.add("i\(i)")}; ck(h.items.count==30 && h.items[0]=="i99","capped at 30"); h.add(String(repeating:"x",count:200_001)); ck(h.items[0]=="i99","oversize skipped")
h.remove("i99"); ck(HistoryStore(file:f,key:k).items[0]=="i98","delete persists"); h.clear(); ck(h.items.isEmpty && !FileManager.default.fileExists(atPath:f.path),"clear removes file")
var m=HistoryStore(file:f,key:nil); m.add("a"); ck(m.items==["a"] && !FileManager.default.fileExists(atPath:f.path),"no key: memory only"); print(n,"passed")
