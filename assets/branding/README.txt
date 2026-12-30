AXIAL Billing — Application Icon Placement

To replace the default Windows executable and window icon with a branded AXIAL icon:
1. Prepare a multi-resolution Windows `.ico` file (containing 16x16, 32x32, 48x48, and 256x256 PNG-compressed layers).
2. Save it directly to:
   windows/runner/resources/app_icon.ico
3. Rebuild the Windows binary (`flutter build windows --release ...`) so `Runner.rc` (`IDI_APP_ICON`) embeds the icon into `axial_billing.exe`.
