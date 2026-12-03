//
//  NotchHeader.swift
//  NotBoringNotch
//
//  Created by Harsh Vardhan  Goswami  on 04/08/24.
//

import Defaults
import SwiftUI

struct NotchHeader: View {
    @EnvironmentObject var vm: NotchViewModel
    @ObservedObject var batteryModel = BatteryStatusViewModel.shared
    @ObservedObject var coordinator = NotchViewCoordinator.shared
    var body: some View {
        GeometryReader { geometry in
            let hasCameraGap = vm.cameraGap > 0
            let wing = max(0, (geometry.size.width - vm.cameraGap) / 2)
            HStack(spacing: 0) {
                let primaryTabs = TabSelectionView(group: hasCameraGap ? .beforeCamera : .all)
                ViewThatFits(in: .horizontal) {
                    primaryTabs.fixedSize()
                    ScrollView(.horizontal) { primaryTabs }.scrollIndicators(.hidden)
                }
                .frame(width: wing, alignment: hasCameraGap ? .trailing : .leading)
                .clipped()
                Color.clear.frame(width: vm.cameraGap)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        if hasCameraGap {
                            TabSelectionView(group: .afterCamera).fixedSize()
                        }
                        Spacer(minLength: 8)
                        statusControls.fixedSize()
                    }
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            if hasCameraGap {
                                TabSelectionView(group: .afterCamera)
                            }
                            statusControls
                        }
                    }
                    .scrollIndicators(.hidden)
                }
                .frame(width: wing, alignment: .trailing)
                .clipped()
            }
            .frame(height: geometry.size.height)
        }
        .foregroundColor(.gray)
    }

    private var statusControls: some View {
            HStack(spacing: 4) {
                if vm.notchState == .open {
                    if isHUDType(coordinator.sneakPeek.type) && coordinator.sneakPeek.show && Defaults[.showOpenNotchHUD] {
                        OpenNotchHUD(type: $coordinator.sneakPeek.type, value: $coordinator.sneakPeek.value, icon: $coordinator.sneakPeek.icon)
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                    } else {
                        if Defaults[.showMirror] {
                            Button(action: {
                                vm.toggleCameraPreview()
                            }) {
                                Capsule()
                                    .fill(.black)
                                    .frame(width: 30, height: 30)
                                    .overlay {
                                        Image(systemName: "web.camera")
                                            .foregroundColor(.white)
                                            .padding()
                                            .imageScale(.medium)
                                    }
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        InboxHeaderButton()
                        if Defaults[.settingsIconInNotch] {
                            Button(action: {
                                DispatchQueue.main.async {
                                    SettingsWindowController.shared.showWindow()
                                }
                                
                            }) {
                                Capsule()
                                    .fill(.black)
                                    .frame(width: 30, height: 30)
                                    .overlay {
                                        Image(systemName: "gear")
                                            .foregroundColor(.white)
                                            .padding()
                                            .imageScale(.medium)
                                    }
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        if Defaults[.showBatteryIndicator] {
                            NotchBatteryView(
                                batteryWidth: 30,
                                isCharging: batteryModel.isCharging,
                                isInLowPowerMode: batteryModel.isInLowPowerMode,
                                isPluggedIn: batteryModel.isPluggedIn,
                                levelBattery: batteryModel.levelBattery,
                                maxCapacity: batteryModel.maxCapacity,
                                timeToFullCharge: batteryModel.timeToFullCharge,
                                isForNotification: false
                            )
                        }
                    }
                }
            }
            .font(.system(.headline, design: .rounded))
    }

    func isHUDType(_ type: SneakContentType) -> Bool {
        switch type {
        case .volume, .brightness, .backlight, .mic:
            return true
        default:
            return false
        }
    }
}

#Preview {
    NotchHeader().environmentObject(NotchViewModel())
}
