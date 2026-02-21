//
//  EventBannerView.swift
//  Solar
//
//  Created by Albert Zhang on 2/19/26.
//


import SwiftUI
import MapKit
import CoreLocation

struct EventBannerView: View {

    let event: Event
    var height: CGFloat = 210
    var cornerRadius: CGFloat = 26

    @State private var bannerUIImage: UIImage? = nil

    var body: some View {
        ZStack {
            if let ui = bannerUIImage {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .onAppear {
            generateMapBanner()
        }
    }

    private func generateMapBanner() {

        // 1️⃣ Check disk cache first
        if let cached = EventBannerCache.shared.loadImage(for: event.sku) {
            bannerUIImage = cached
            return
        }

        guard bannerUIImage == nil else { return }

        let locationString = [event.city, event.region, event.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        guard !locationString.isEmpty else { return }

        let geocoder = CLGeocoder()

        geocoder.geocodeAddressString(locationString) { placemarks, error in
            guard let coordinate = placemarks?.first?.location?.coordinate else { return }

            let camera = MKMapCamera()
            camera.centerCoordinate = coordinate
            camera.pitch = 65
            camera.altitude = 2500
            camera.heading = 0

            let options = MKMapSnapshotter.Options()
            options.camera = camera
            options.mapType = .satelliteFlyover
            options.size = CGSize(width: 1400, height: 700)
            options.showsBuildings = true
            options.pointOfInterestFilter = .excludingAll

            let snapshotter = MKMapSnapshotter(options: options)

            snapshotter.start { snapshot, error in
                guard let snapshot = snapshot else { return }

                DispatchQueue.main.async {
                    let image = snapshot.image
                    bannerUIImage = image

                    // 2️⃣ Save to disk
                    EventBannerCache.shared.saveImage(image, for: event.sku)
                }
            }
        }
    }
}
