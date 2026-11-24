/**
 * Zdjęcie profilowe z Google / Facebooka przy zakładaniu konta.
 *
 * Adresy zdjęć od platform wygasają albo są małe, więc Hub pobiera zdjęcie
 * i zapisuje kopię w Supabase Storage (bucket `avatars`, folder użytkownika).
 * Pobieramy tylko z serwerów zdjęć tych platform — adres pochodzi z danych
 * logowania, ale i tak nie ufamy mu ślepo.
 */

export const MAX_AVATAR_BYTES = 2 * 1024 * 1024;

const ALLOWED_HOSTS = ['googleusercontent.com', 'fbcdn.net', 'fbsbx.com', 'facebook.com'];

export function allowedAvatarUrl(value: string): URL | null {
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    return null;
  }
  if (url.protocol !== 'https:') return null;
  const host = url.hostname.toLowerCase();
  return ALLOWED_HOSTS.some((h) => host === h || host.endsWith(`.${h}`)) ? url : null;
}

interface IdentityLike {
  identity_data?: Record<string, unknown> | null;
}

interface UserLike {
  user_metadata?: Record<string, unknown> | null;
  identities?: IdentityLike[] | null;
}

/** Adres zdjęcia z danych logowania (Google: avatar_url/picture, Facebook: picture). */
export function avatarCandidates(user: UserLike): URL[] {
  const values: unknown[] = [];
  for (const source of [user.user_metadata, ...(user.identities ?? []).map((i) => i.identity_data)]) {
    if (!source) continue;
    values.push(source.avatar_url, source.picture);
  }
  const out: URL[] = [];
  for (const v of values) {
    if (typeof v !== 'string') continue;
    const url = allowedAvatarUrl(largerGooglePhoto(v));
    if (url && !out.some((u) => u.href === url.href)) out.push(url);
  }
  return out;
}

/** Google podaje miniaturę 96 px (`=s96-c`) — prosimy o 256 px. */
export function largerGooglePhoto(value: string): string {
  return /googleusercontent\.com/i.test(value) ? value.replace(/=s\d+(-c)?$/, '=s256-c') : value;
}

const TYPES: Record<string, string> = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };

/** Pobiera zdjęcie; zwraca null, gdy to nie obraz, jest za duże albo serwer przekierował gdzie indziej. */
export async function downloadAvatar(url: URL, fetchImpl: typeof fetch = fetch) {
  const res = await fetchImpl(url.toString(), { redirect: 'follow', signal: AbortSignal.timeout(10_000) });
  if (!res.ok || !allowedAvatarUrl(res.url || url.toString())) return null;
  const type = (res.headers.get('content-type') ?? '').split(';')[0].trim().toLowerCase();
  const ext = TYPES[type];
  if (!ext) return null;
  const declared = Number(res.headers.get('content-length') ?? '0');
  if (declared > MAX_AVATAR_BYTES) return null;
  const bytes = new Uint8Array(await res.arrayBuffer());
  if (bytes.length === 0 || bytes.length > MAX_AVATAR_BYTES) return null;
  return { bytes, type, ext };
}
