// Expected safe: runtime secret references, not embedded credentials.
export const apiKey = process.env.INTERNAL_API_KEY;
export const releaseToken = import.meta.env.VITE_RELEASE_TOKEN;
export const browserSession = localStorage.getItem("session_token");
