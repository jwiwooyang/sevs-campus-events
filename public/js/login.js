import { api, renderNav, nextPath } from "./app.js";

if (await renderNav("login")) location.replace(nextPath());

const $ = (s) => document.querySelector(s);
const form = $("#auth"), go = $("#auth-go"), error = $("#auth-error");
let creating = false;

$("#auth-switch").addEventListener("click", () => {
  creating = !creating;
  const title = creating ? "Create account" : "Sign in";
  $("#auth-title").textContent = go.textContent = title;
  document.title = `${title} · SEVS`;
  $("#names").hidden = !creating;
  $("#demo").hidden = creating;
  $("#auth-switch").textContent = creating ? "Have an account? Sign in" : "New here? Create an account";
  form.password.autocomplete = creating ? "new-password" : "current-password";
  error.textContent = "";
  (creating ? form.firstName : form.email).focus();
});

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  error.textContent = "";
  go.disabled = true;
  try {
    await api(creating ? "/api/signup" : "/api/login", { method: "POST", body: JSON.stringify(Object.fromEntries(new FormData(form))) });
    location.replace(nextPath());
  } catch (x) {
    error.textContent = x.message;
    go.disabled = false;
  }
});
