//
//  BannerGenerator.swift
//  Solar
//
//  Created by Albert Zhang on 2/19/26.
//


import MapKit
import UIKit

final class BannerGenerator {

    func generate(for event: Event) {

        let locationString = [event.city, event.region, event.country]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        guard !locationString.isEmpty else { return }

        let geocoder = CLGeocoder()

        geocoder.geocodeAddressString(locationString) { placemarks, _ in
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

            snapshotter.start { snapshot, _ in
                guard let snapshot = snapshot else { return }
                EventBannerCache.shared.saveImage(snapshot.image, for: event.sku)
            }
        }
    }
}