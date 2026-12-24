import SwiftUI
import CoreLocation

struct Moon: View {
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var high = false
    var body: some View {
        ZStack {
            Canvas { context, size in
                for i in 1...45 {
                    let p = CGRect(x: Double(i*37%101)/101 * size.width, y: Double(i*29%97)/97 * size.height, width: i%4 == 0 ? 2 : 1, height: 1.5)
                    context.fill(Path(ellipseIn: p), with: .color(.white.opacity(0.55)))
                }
            }
            ZStack {
                Circle().fill(RadialGradient(colors: [.white,Color(red:0.80,green:0.79,blue:0.95),.indigo], center:.topLeading, startRadius:10,endRadius:105))
                    .overlay {
                        Canvas { ctx, size in
                            for i in 0..<180 {
                                let r = CGFloat(1 + (i*i % 13))
                                ctx.fill(Path(ellipseIn: CGRect(x: CGFloat(i*47%79)-5, y: CGFloat(i*23%89)-8,width:r,height:r)),with:.color(.indigo.opacity(0.06)))
                            }
                        }.clipShape(Circle())
                    }.frame(width:68,height:68).shadow(color:lilac.opacity(0.45),radius:15)
                Ellipse().trim(from:0,to:0.5).stroke(.white.opacity(0.75),lineWidth:1).frame(width:101,height:24).rotationEffect(.degrees(-22))
                Circle().fill(.white).frame(width:5,height:5).offset(x:41,y:-7)
            }
            .offset(x: reduced ? 0 : high ? 4 : -4,y: reduced ? 0 : high ? -7 : 7)
            .animation(reduced ? nil : .easeInOut(duration:4).repeatForever(autoreverses:true),value:high)
        }.frame(width:110,height:90).onAppear { high = true }.accessibilityHidden(true)
    }
}

struct City: Codable, Identifiable, Equatable {
    let name: String
    var admin1: String?
    var country: String?
    let latitude: Double
    let longitude: Double
    var id: String { "\(latitude),\(longitude)" }
    var label: String { [name,admin1,country].compactMap { $0 }.joined(separator:", ") }
}
struct Cities: Decodable { var results: [City]? }
struct Conditions: Decodable {
    var time: Double
    var temperature_2m: Double
    var weather_code: Int
    var is_day: Int
    var description: String {
        switch weather_code {
        case 0: return "Clear"
        case 1...2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45,48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67,80...82: return "Rain"
        case 71...77,85...86: return "Snow"
        case 95...99: return "Thunderstorms"
        default: return "Current conditions"
        }
    }
    var icon: String {
        switch weather_code {
        case 0: return is_day == 1 ? "sun.max.fill" : "moon.stars.fill"
        case 1...2: return is_day == 1 ? "cloud.sun.fill" : "cloud.moon.fill"
        case 45,48: return "cloud.fog.fill"
        case 51...67,80...82: return "cloud.rain.fill"
        case 71...77,85...86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
}
struct Forecast: Decodable { let current: Conditions }

@MainActor final class Weather: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var city: City?
    @Published var current: Conditions?
    @Published var results: [City] = []
    @Published var message = ""
    @Published var failed = false
    private let manager = CLLocationManager()
    private var waiting = false
    private var generation = 0
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        if let data = UserDefaults.standard.data(forKey:"weatherCity") {
            city = try? JSONDecoder().decode(City.self,from:data)
        }
    }
    func select(_ newCity: City?) {
        cancel()
        city = newCity
        current = nil
        failed = false
        if let newCity { UserDefaults.standard.set(try? JSONEncoder().encode(newCity),forKey:"weatherCity") }
        else { UserDefaults.standard.removeObject(forKey:"weatherCity") }
    }
    func cancel() { waiting = false; generation += 1; message = ""; results = [] }
    func locate() {
        cancel()
        waiting = true
        message = "Finding your area…"
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        else { requestLocation() }
    }
    private func requestLocation() {
        guard waiting else { return }
        switch manager.authorizationStatus {
        case .authorizedAlways,.authorizedWhenInUse: manager.requestLocation()
        case .denied,.restricted: waiting = false; message = "Location is off. Search for a city instead."
        default: break
        }
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in self.requestLocation() }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in
            guard self.waiting else { return }
            self.select(City(name:"Nearby",latitude:(c.latitude*100).rounded()/100,longitude:(c.longitude*100).rounded()/100))
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if self.waiting { self.waiting = false; self.message = "Location unavailable. Search for a city." }
        }
    }
    func fetch<T: Decodable>(_ base: String, _ args: [String:String]) async throws -> T {
        var url = URLComponents(string:base)!
        url.queryItems = args.map { URLQueryItem(name:$0.key,value:$0.value) }
        var request = URLRequest(url:url.url!,timeoutInterval:15)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data,response) = try await URLSession.shared.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self,from:data)
    }
    func search(_ name: String) async {
        cancel()
        let ticket = generation
        message = "Searching…"
        do {
            let places: Cities = try await fetch("https://geocoding-api.open-meteo.com/v1/search",["name":name,"count":"6"])
            guard ticket == generation else { return }
            results = places.results ?? []
            message = results.isEmpty ? "No matches. Try a nearby city." : ""
        } catch { if ticket == generation { message = "Search unavailable. Check your connection." } }
    }
    func refresh() async {
        guard let c = city else { return }
        do {
            let report: Forecast = try await fetch("https://api.open-meteo.com/v1/forecast",["latitude":String(c.latitude),"longitude":String(c.longitude),"current":"temperature_2m,weather_code,is_day","timeformat":"unixtime"])
            guard !Task.isCancelled, city == c else { return }
            current = report.current
            failed = false
        } catch { if !Task.isCancelled && city == c { failed = true } }
    }
}

struct WeatherRow: View {
    @StateObject var weather = Weather()
    @State private var sheet = false
    @State private var name = ""
    @Environment(\.scenePhase) var phase
    var body: some View {
        Button { sheet = true } label: {
            HStack {
                Image(systemName:weather.current?.icon ?? "cloud.sun").symbolRenderingMode(.multicolor)
                if let c = weather.city {
                    if let v = weather.current {
                        Text("\(Int(v.temperature_2m.rounded()))°C").bold()
                        Text(v.description).foregroundStyle(.white)
                    } else { Text(weather.failed ? "Retry weather" : "Updating…") }
                    Spacer()
                    Text(c.name).lineLimit(1)
                } else { Text("Set up local weather"); Spacer() }
                Image(systemName:"chevron.right").font(.caption)
            }.font(.subheadline)
        }.accessibilityIdentifier("Weather")
        .task(id:weather.city) {
            while !Task.isCancelled && weather.city != nil {
                await weather.refresh()
                do { try await Task.sleep(for:.seconds(900)) } catch { return }
            }
        }
        .onChange(of:phase) { if phase == .active { Task { await weather.refresh() } } }
        .onChange(of:weather.city) { sheet = false }
        .sheet(isPresented:$sheet,onDismiss:{ weather.cancel() }) {
            NavigationStack {
                Form {
                    if let city = weather.city {
                        Section(city.name) {
                            if let v = weather.current {
                                Text("\(v.description) · \(Int(v.temperature_2m.rounded()))°C")
                                Text("As of " + Date(timeIntervalSince1970:v.time).formatted()).font(.caption)
                            }
                            if weather.failed { Text("Could not refresh. Showing the last available reading.").foregroundStyle(.orange) }
                            Button("Refresh now") { Task { await weather.refresh() } }
                            Button("Forget location",role:.destructive) { weather.select(nil) }
                        }
                    }
                    Section {
                        TextField("City",text:$name).submitLabel(.search).onSubmit { Task { await weather.search(name) } }
                        Button("Search") { Task { await weather.search(name) } }.disabled(name.trimmingCharacters(in:.whitespaces).isEmpty)
                        Button("Use my location") { weather.locate() }
                        if !weather.message.isEmpty { Text(weather.message) }
                        ForEach(weather.results) { c in Button(c.label) { weather.select(c); sheet = false } }
                    } footer: { Text("City searches or rounded coordinates are sent to Open-Meteo. Conditions refresh every 15 minutes. Location is sampled only when requested.") }
                    Link("Weather by Open-Meteo",destination:URL(string:"https://open-meteo.com/")!)
                }.navigationTitle("Local weather").toolbar { Button("Done") { sheet = false } }
            }
        }
    }
}
