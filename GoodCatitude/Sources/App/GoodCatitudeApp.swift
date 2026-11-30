//
//  GoodCatitudeApp.swift
//  GoodCatitude
//
//  Created by Ivo Vilas Boas  on 12/12/2024.
//

import ComposableArchitecture
import SwiftUI

@main
struct GoodCatitudeApp: App {
  init() {
    UITestingEnvironment.prepareDependenciesIfNeeded()
  }

  var body: some Scene {
    WindowGroup {
      AppView(
        store: Store(initialState: AppFeature.State()) {
          AppFeature()
        }
      )
    }
  }
}
