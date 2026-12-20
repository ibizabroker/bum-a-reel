const REPO_URL = 'https://github.com/ibizabroker/bum-a-reel';

export interface Release {
  readonly version: string | null;
  readonly downloadUrl: string;
  readonly releasesUrl: string;
  readonly repoUrl: string;
}

const version = import.meta.env.VITE_RELEASE_VERSION || null;
const dmg = import.meta.env.VITE_RELEASE_DMG_URL || null;

export const release: Release = {
  version,
  downloadUrl: dmg ?? `${REPO_URL}/releases/latest`,
  releasesUrl: `${REPO_URL}/releases/latest`,
  repoUrl: REPO_URL,
};
