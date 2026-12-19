const REPO_URL = 'https://github.com/ibizabroker/bum-a-reel';

export interface Release {
  readonly version: string | null;
  readonly downloadUrl: string;
  readonly releasesUrl: string;
  readonly repoUrl: string;
  readonly brewTap: string;
  readonly brewInstall: string;
}

const version = import.meta.env.VITE_RELEASE_VERSION || null;
const dmg = import.meta.env.VITE_RELEASE_DMG_URL || null;

// Lines from the README: the cask lives in this repo, so the tap needs the explicit URL.
export const release: Release = {
  version,
  downloadUrl: dmg ?? `${REPO_URL}/releases/latest`,
  releasesUrl: `${REPO_URL}/releases/latest`,
  repoUrl: REPO_URL,
  brewTap: `brew tap ibizabroker/bum-a-reel ${REPO_URL}`,
  brewInstall: 'brew install --cask ibizabroker/bum-a-reel/bum-a-reel',
};
