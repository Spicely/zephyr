class UpgradeInfo {
  final bool isForceUpgrade, isUpgrade, isSilentUpgrade;
  final String versionCode, versionDesc, fileUrl;

  const UpgradeInfo({
    this.isForceUpgrade = false,
    this.isSilentUpgrade = false,
    this.isUpgrade = false,
    this.versionCode = '',
    this.versionDesc = '',
    this.fileUrl = '',
  });
}

typedef UpgradeModel = UpgradeInfo;
