// SPDX-License-Identifier: GPL-3.0-or-later
import AVFoundation

// Virtual scan clock, real reply and visibility rules. Times are assumptions.
func revealChecks() throws {
    func simulate(_ reveal:Int, erase:Int=10000, hold:Bool=false) -> [Int] {
        var queue=SpeechQueue(), tracker=Replies()
        _=tracker.observe([]); _=tracker.observe([])
        var rendering:Job?, ready=0, free=0, starts=[Int]()
        for t in stride(from:0,through:5000,by:10) {
            if t % pollMS == 0 {
                let lines:[String] = t>=erase ? [] : t<reveal ? ["Settings"] : ["Settings","control voice and speed"]
                queue.update(lines,at:Double(t))
                // Experimental one-tick hold applies only in this fixture.
                if !(hold && t==300 && lines.count==1), let phrase=tracker.observe(lines) {
                    queue.append(phrase,sources:tracker.sources)
                }
            }
            if let job=rendering, t>ready, queue.scanned>Double(ready) {
                rendering=nil
                if queue.playable(job,ready:Double(ready),at:Double(t)) {
                    starts.append(t)
                    free=t+560
                }
            }
            if rendering==nil, t>=free, let job=queue.pop(), queue.current(job,at:Double(t)) {
                rendering=job
                ready=t+(job.phrase=="Settings" ? 140 : job.phrase.hasPrefix("Settings") ? 430 : 330)
            }
        }
        return starts
    }
    guard simulate(0)==[900], simulate(600)==[600,1500], simulate(2100)==[600,3000],
          simulate(600,erase:900)==[600], simulate(600,erase:1200)==[600],
          simulate(600,hold:true)==[1500], simulate(600,erase:1200,hold:true).isEmpty
    else { throw TestFailure("reveal or erasure clock") }
    print("PASS virtual reveal, short-heading hold comparison and erasure")
}

func timingChecks() throws {
    let worker=PiperWorker()
    defer { worker.close() }
    let start=now()
    let warmup=try worker.render("")
    print("Cold wall / model ms",Int(now()-start),Int(warmup.loadMS))
    for (i,text) in ["Settings","control voice and speed","Settings control voice and speed"].enumerated() {
        var times=[Int](), synth=[Int](), durations=[Int](), silence=[Int]()
        for _ in 0..<5 {
            let tick=now()
            let clip=try worker.render(text)
            times.append(Int(now()-tick))
            synth.append(Int(clip.synthesisMS))
            let sound=try AVAudioPlayer(data:clip.data)
            durations.append(Int(sound.duration*1000))
            guard clip.loadMS==0, sound.numberOfChannels==1, clip.data[36..<40]==Data("data".utf8),
                  clip.data[34]==16 else {throw TestFailure("PCM fixture format or model reload")}
            let samples=clip.data.dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to:Int16.self)) }
            let size=Int(sound.format.sampleRate/100)
            var gap=0, longest=0, voiced=false
            for offset in stride(from:0,through:samples.count-size,by:size) {
                let power=samples[offset..<(offset+size)].reduce(0.0){ $0+Double($1)*Double($1) }/Double(size)
                if power>pow(32768.0*0.01,2) { voiced=true; longest=max(longest,gap); gap=0 }
                else if voiced { gap+=10 }
            }
            guard voiced else { throw TestFailure("silent synthesis") }
            silence.append(longest)
        }
        print("Fixture",i,"median wall / synthesis / duration ms",times.sorted()[2],synth.sorted()[2],durations.sorted()[2],"max internal quiet ms",silence.max()!)
    }
}
