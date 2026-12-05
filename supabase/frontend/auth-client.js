import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = "https://svnhtntphdbmcyshrcgk.supabase.co";
const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_tMI1eO5SGgRL8pWt8GJpzQ_ne3k4Lsy";
const PROFILE_SETUP_URL = SUPABASE_URL + "/functions/v1/profile-setup";
const REDIRECT_URL = "https://playearn777.github.io/digital-marketplace/";

const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
    storage: window.localStorage
  }
});

function cleanError(error) {
  const message = String(error?.message || "Request failed");
  if (/invalid login credentials/i.test(message)) return "Email or password is incorrect.";
  if (/user already registered/i.test(message)) return "An account already exists for this email.";
  if (/password.*(weak|short|least)/i.test(message)) return "Choose a stronger password (at least 8 characters).";
  if (/username/i.test(message)) return message;
  return message;
}

async function setupProfile(accessToken, profile) {
  const response = await fetch(PROFILE_SETUP_URL, {
    method: "POST",
    headers: {
      "Authorization": "Bearer " + accessToken,
      "Content-Type": "application/json"
    },
    body: JSON.stringify({
      username: profile.username,
      display_name: profile.displayName || profile.username,
      referral_code: profile.referralCode || null
    })
  });

  const result = await response.json().catch(() => ({}));
  if (!response.ok || result.error) {
    throw new Error(cleanError(result.error || "Profile setup failed"));
  }
  return result;
}

export const WMAuth = {
  async signUp({ email, password, username, displayName, referralCode }) {
    const cleanEmail = String(email || "").trim().toLowerCase();
    const cleanUsername = String(username || "").trim();

    if (!cleanEmail || !cleanEmail.includes("@")) throw new Error("Enter a valid email address.");
    if (String(password || "").length < 8) throw new Error("Password must be at least 8 characters.");
    if (!/^[A-Za-z0-9_]{3,32}$/.test(cleanUsername)) {
      throw new Error("Username must be 3–32 letters, numbers, or underscores.");
    }

    const { data, error } = await supabase.auth.signUp({
      email: cleanEmail,
      password,
      options: {
        emailRedirectTo: REDIRECT_URL,
        data: { username: cleanUsername }
      }
    });
    if (error) throw new Error(cleanError(error));
    if (!data.session?.access_token || !data.user?.id) {
      throw new Error("Registration was created, but no active session was returned. Sign in after completing any required verification.");
    }

    const profile = await setupProfile(data.session.access_token, {
      username: cleanUsername,
      displayName,
      referralCode
    });

    return { user: data.user, session: data.session, profile };
  },

  async signIn({ email, password }) {
    const { data, error } = await supabase.auth.signInWithPassword({
      email: String(email || "").trim().toLowerCase(),
      password
    });
    if (error) throw new Error(cleanError(error));
    return data;
  },

  async signOut() {
    const { error } = await supabase.auth.signOut();
    if (error) throw new Error(cleanError(error));
  },

  async getSession() {
    const { data, error } = await supabase.auth.getSession();
    if (error) throw new Error(cleanError(error));
    return data.session;
  },

  async requestPasswordReset(email) {
    const { error } = await supabase.auth.resetPasswordForEmail(
      String(email || "").trim().toLowerCase(),
      { redirectTo: REDIRECT_URL + "?password-reset=1" }
    );
    if (error) throw new Error(cleanError(error));
    return true;
  },

  async updatePassword(password) {
    if (String(password || "").length < 8) throw new Error("Password must be at least 8 characters.");
    const { error } = await supabase.auth.updateUser({ password });
    if (error) throw new Error(cleanError(error));
    return true;
  },

  onAuthStateChange(callback) {
    return supabase.auth.onAuthStateChange(callback);
  }
};

window.WMAuth = WMAuth;
