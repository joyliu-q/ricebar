import SwiftUI

struct WeatherButton: View {
    @ObservedObject private var weatherManager = WeatherManager.shared
    
    var body: some View {
        Button(action: {}) {
            HStack {
                IconView(systemName: weatherManager.weather?.symbol ?? "circle.dashed")
                
                if let temp = weatherManager.weather?.temperature {
                    Text(String(format: "%.0f°", temp))
                        .foregroundColor(.white)
                } else {
                    Text("--°")
                        .foregroundColor(.white)
                }
            }
            .hoverable(scale: 1.05)
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            weatherManager.requestUserLocation()
        }
    }
} 
