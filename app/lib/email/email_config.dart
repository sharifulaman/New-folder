/// Gmail reading setup (section 7, "Email"). These are NOT secrets: Google client ids are public.
///
/// To turn email on, make a Google Cloud project (once):
///  1. Enable the "Gmail API".
///  2. OAuth consent screen: External, add your own Gmail as a test user, scope gmail.readonly.
///  3. Create an OAuth client "Android": package com.shabbirashab.takzo + the SHA-1 of your signing key.
///  4. Create an OAuth client "Web application" and paste its client id below.
/// While the project is in "Testing", Google asks you to sign in again about every 7 days.
/// Must be the Web application client ID used for Gmail authorization. Client IDs are public.
const kGoogleWebClientId = '178146629037-knva29kf73ufgkcnn71u0ab67bkapaur.apps.googleusercontent.com';

/// Email addresses banks send from. Only these are searched. ASSUMPTION: not checked against real
/// bank emails yet; add or fix a domain when a bank's email is missed.
const kBankEmailDomains = [
  'bracbank.com',
  'primebank.com.bd',
  'thecitybank.com',
  'ebl.com.bd',
  'dutchbanglabank.com',
  'dbbl.com.bd',
  'islamibankbd.com',
  'mtb.com.bd',
  'ucb.com.bd',
  'sc.com',
  'nrbcommercialbank.com',
  'bkash.com',
  'nagad.com.bd',
];
