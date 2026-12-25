//! Windows: Bluetooth levels the system stores, the BLE Battery Service, Xbox
//! controllers and the computer itself.

use super::{address_key, find_address, Source};
use crate::model::{Charging, DeviceKind, Reading};
use std::collections::HashMap;
use windows::{
    core::GUID,
    Devices::{
        Bluetooth::{
            BluetoothCacheMode, BluetoothConnectionStatus, BluetoothLEDevice,
            GenericAttributeProfile::{GattCharacteristicUuids, GattCommunicationStatus, GattServiceUuids},
        },
        Enumeration::DeviceInformation,
    },
    Storage::Streams::DataReader,
    Win32::{
        Devices::{DeviceAndDriverInstallation::*, Properties::*},
        Foundation::DEVPROPKEY,
        System::{
            Com::{CoInitializeEx, CoUninitialize, COINIT_MULTITHREADED},
            Power::{GetSystemPowerStatus, SYSTEM_POWER_STATUS},
        },
        UI::Input::XboxController::*,
    },
};

/// Battery percentage as shown in Windows Settings. In wide use, but not documented by Microsoft.
const BATTERY: DEVPROPKEY =
    DEVPROPKEY { fmtid: GUID::from_u128(0x104EA319_6EE2_4701_BD47_8DDBF425BBE5), pid: 2 };
/// Whether a Bluetooth device is connected now. Also undocumented.
const CONNECTED: DEVPROPKEY =
    DEVPROPKEY { fmtid: GUID::from_u128(0x83DA6326_97A6_4088_9453_A1923F573B29), pid: 15 };

struct DeviceSet(HDEVINFO);
impl Drop for DeviceSet {
    fn drop(&mut self) {
        // SAFETY: the handle came from SetupDiGetClassDevsW and is freed once.
        let _ = unsafe { SetupDiDestroyDeviceInfoList(self.0) };
    }
}

impl DeviceSet {
    fn property(&self, dev: &SP_DEVINFO_DATA, key: &DEVPROPKEY) -> Option<(DEVPROPTYPE, Vec<u8>)> {
        let mut kind = DEVPROPTYPE::default();
        let mut buf = [0u8; 1024];
        let mut size = 0u32;
        // SAFETY: all pointers are to live locals and the buffer length is passed along.
        unsafe { SetupDiGetDevicePropertyW(self.0, dev, key, &mut kind, Some(&mut buf), Some(&mut size), 0) }.ok()?;
        Some((kind, buf[..(size as usize).min(buf.len())].to_vec()))
    }

    fn string(&self, dev: &SP_DEVINFO_DATA, key: &DEVPROPKEY) -> Option<String> {
        let (kind, bytes) = self.property(dev, key)?;
        if kind != DEVPROP_TYPE_STRING {
            return None;
        }
        let wide: Vec<u16> = bytes.chunks_exact(2).map(|c| u16::from_le_bytes([c[0], c[1]])).collect();
        Some(String::from_utf16_lossy(&wide).trim_end_matches('\0').trim().to_owned())
    }

    fn byte(&self, dev: &SP_DEVINFO_DATA, key: &DEVPROPKEY) -> Option<u8> {
        self.property(dev, key)?.1.first().copied()
    }
}

pub struct PnpBattery;

#[derive(Default)]
struct Node {
    level: Option<u8>,
    connected: Option<bool>,
    /// The device's own name; service nodes have names like "X Hands-Free AG".
    name: Option<String>,
    service_name: Option<String>,
}

impl Source for PnpBattery {
    fn name(&self) -> &'static str {
        "Windows Bluetooth"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        // SAFETY: no class filter and no parent window; the result is owned by DeviceSet.
        let set = unsafe { SetupDiGetClassDevsW(None, None, None, DIGCF_ALLCLASSES | DIGCF_PRESENT) }
            .map(DeviceSet)
            .map_err(|e| e.to_string())?;
        let mut nodes: HashMap<String, Node> = HashMap::new();
        for i in 0.. {
            let mut dev =
                SP_DEVINFO_DATA { cbSize: std::mem::size_of::<SP_DEVINFO_DATA>() as u32, ..Default::default() };
            // SAFETY: `dev` is a live local with its size set, as the call requires.
            if unsafe { SetupDiEnumDeviceInfo(set.0, i, &mut dev) }.is_err() {
                break;
            }
            let Some(instance) = set.string(&dev, &DEVPKEY_Device_InstanceId) else { continue };
            let instance = instance.to_uppercase();
            if !instance.starts_with("BTH") {
                continue;
            }
            let Some(address) = find_address(&instance) else { continue };
            let node = nodes.entry(address).or_default();
            node.level = node.level.or(set.byte(&dev, &BATTERY).filter(|l| *l <= 100));
            node.connected = node.connected.or(set.byte(&dev, &CONNECTED).map(|b| b != 0));
            let name = set
                .string(&dev, &DEVPKEY_Device_FriendlyName)
                .or_else(|| set.string(&dev, &DEVPKEY_Device_DeviceDesc))
                .filter(|n| !n.is_empty());
            if instance.contains(r"\DEV_") {
                node.name = node.name.take().or(name);
            } else {
                node.service_name = node.service_name.take().or(name);
            }
        }
        Ok(nodes
            .into_iter()
            .filter(|(_, n)| n.level.is_some())
            .map(|(address, n)| {
                let name = n.name.or(n.service_name).unwrap_or_else(|| "Bluetooth device".into());
                let mut r = Reading::new(address_key(&address), name, self.name());
                r.level = n.level;
                // Windows keeps the last level after a device leaves, so without
                // proof of a connection it must not be shown as live.
                r.connected = n.connected.unwrap_or(false);
                r
            })
            .collect())
    }
}

pub struct BleBattery;

impl Source for BleBattery {
    fn name(&self) -> &'static str {
        "Bluetooth LE"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        struct Com(bool);
        impl Drop for Com {
            fn drop(&mut self) {
                if self.0 {
                    // SAFETY: balances the successful CoInitializeEx on this thread.
                    unsafe { CoUninitialize() }
                }
            }
        }
        // SAFETY: called once on this thread, before any WinRT use.
        let _com = Com(unsafe { CoInitializeEx(None, COINIT_MULTITHREADED) }.is_ok());
        self.connected_devices().map_err(|e| e.to_string())
    }
}

impl BleBattery {
    fn connected_devices(&self) -> windows::core::Result<Vec<Reading>> {
        let filter = BluetoothLEDevice::GetDeviceSelectorFromConnectionStatus(BluetoothConnectionStatus::Connected)?;
        let mut out = Vec::new();
        for info in DeviceInformation::FindAllAsyncAqsFilter(&filter)?.get()? {
            // Not every device has the service, and some refuse; neither is a failure.
            if let Ok(Some(r)) = self.one(&info) {
                out.push(r);
            }
        }
        Ok(out)
    }

    fn one(&self, info: &DeviceInformation) -> windows::core::Result<Option<Reading>> {
        let device = BluetoothLEDevice::FromIdAsync(&info.Id()?)?.get()?;
        let result = (|| {
            let services = device.GetGattServicesForUuidAsync(GattServiceUuids::Battery()?)?.get()?;
            if services.Status()? != GattCommunicationStatus::Success {
                return Ok(None);
            }
            let mut level = None;
            for service in services.Services()? {
                let read = (|| -> windows::core::Result<Option<u8>> {
                    let found =
                        service.GetCharacteristicsForUuidAsync(GattCharacteristicUuids::BatteryLevel()?)?.get()?;
                    for c in found.Characteristics()? {
                        let value = c.ReadValueWithCacheModeAsync(BluetoothCacheMode::Uncached)?.get()?;
                        if value.Status()? == GattCommunicationStatus::Success {
                            let reader = DataReader::FromBuffer(&value.Value()?)?;
                            if reader.UnconsumedBufferLength()? > 0 {
                                return Ok(Some(reader.ReadByte()?));
                            }
                        }
                    }
                    Ok(None)
                })();
                let _ = service.Close();
                level = level.or(read.ok().flatten());
            }
            let address = format!("{:012x}", device.BluetoothAddress()?);
            let name = device.Name()?.to_string();
            Ok(level.filter(|l| *l <= 100).map(|l| {
                Reading { level: Some(l), ..Reading::new(address_key(&address), name, self.name()) }
            }))
        })();
        // An open handle would keep the accessory's radio awake.
        let _ = device.Close();
        result
    }
}

pub struct XInput;

impl Source for XInput {
    fn name(&self) -> &'static str {
        "Xbox controllers"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let mut out = Vec::new();
        for slot in 0..XUSER_MAX_COUNT {
            let mut info = XINPUT_BATTERY_INFORMATION::default();
            // SAFETY: `info` is a live local of the type the call fills in.
            let code = unsafe { XInputGetBatteryInformation(slot, BATTERY_DEVTYPE_GAMEPAD, &mut info) };
            // Wired and unknown types carry no useful level.
            if code != 0 || !matches!(info.BatteryType, BATTERY_TYPE_ALKALINE | BATTERY_TYPE_NIMH) {
                continue;
            }
            let mut r = Reading::new(format!("xinput:{slot}"), format!("Controller {}", slot + 1), self.name());
            r.kind = DeviceKind::Controller;
            r.approximate = true;
            r.level = Some(match info.BatteryLevel {
                BATTERY_LEVEL_FULL => 90,
                BATTERY_LEVEL_MEDIUM => 55,
                BATTERY_LEVEL_LOW => 15,
                _ => 5,
            });
            out.push(r);
        }
        Ok(out)
    }
}

pub struct Computer;

impl Source for Computer {
    fn name(&self) -> &'static str {
        "This computer"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let mut s = SYSTEM_POWER_STATUS::default();
        // SAFETY: `s` is a live local of the type the call fills in.
        unsafe { GetSystemPowerStatus(&mut s) }.map_err(|e| e.to_string())?;
        // 128 is "no battery"; 255 is "unknown" for either field.
        if s.BatteryFlag == 255 || s.BatteryFlag & 128 != 0 || s.BatteryLifePercent > 100 {
            return Ok(vec![]);
        }
        let mut r = Reading::new("computer", "This computer", self.name());
        r.kind = DeviceKind::Computer;
        r.level = Some(s.BatteryLifePercent);
        r.charging = if s.BatteryFlag & 8 != 0 {
            Charging::Charging
        } else if s.ACLineStatus == 1 && s.BatteryLifePercent >= 95 {
            Charging::Full
        } else if s.ACLineStatus == 0 {
            Charging::Discharging
        } else {
            Charging::Unknown
        };
        Ok(vec![r])
    }
}
