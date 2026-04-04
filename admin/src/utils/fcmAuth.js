// Base64URL Encoding Utils
function base64urlEncode(source) {
    let encoded = btoa(source);
    encoded = encoded.replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    return encoded;
}

function str2ab(str) {
    const buf = new ArrayBuffer(str.length);
    const bufView = new Uint8Array(buf);
    for (let i = 0, strLen = str.length; i < strLen; i++) {
        bufView[i] = str.charCodeAt(i);
    }
    return buf;
}

export async function getFcmAccessToken(serviceAccountJsonStr) {
    let sa;
    try {
        sa = JSON.parse(serviceAccountJsonStr);
    } catch (e) {
        throw new Error("Invalid Service Account JSON format in VITE_FIREBASE_SERVICE_ACCOUNT variable.");
    }

    const header = { alg: "RS256", typ: "JWT" };
    const now = Math.floor(Date.now() / 1000);
    const claimSet = {
        iss: sa.client_email,
        sub: sa.client_email,
        aud: "https://oauth2.googleapis.com/token",
        exp: now + 3600,
        iat: now,
        scope: "https://www.googleapis.com/auth/firebase.messaging"
    };

    const encodedHeader = base64urlEncode(JSON.stringify(header));
    const encodedClaimSet = base64urlEncode(JSON.stringify(claimSet));
    const signatureInput = `${encodedHeader}.${encodedClaimSet}`;

    // Clean up PEM format
    const pemCore = sa.private_key
        .replace(/-----BEGIN PRIVATE KEY-----/g, "")
        .replace(/-----END PRIVATE KEY-----/g, "")
        .replace(/\s+/g, "");

    const binaryDerString = atob(pemCore);
    const binaryDer = str2ab(binaryDerString);
    
    // Import Native Crypto Key
    const cryptoKey = await window.crypto.subtle.importKey(
        "pkcs8",
        binaryDer,
        { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
        false,
        ["sign"]
    );

    // Sign JWT Native
    const signatureBytes = await window.crypto.subtle.sign(
        "RSASSA-PKCS1-v1_5",
        cryptoKey,
        str2ab(signatureInput)
    );

    const signatureBase64 = base64urlEncode(String.fromCharCode.apply(null, new Uint8Array(signatureBytes)));
    const jwt = `${signatureInput}.${signatureBase64}`;

    // Trade JWT for Google Access Token natively
    const res = await fetch("https://oauth2.googleapis.com/token", {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
            grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
            assertion: jwt
        })
    });

    if (!res.ok) {
        throw new Error("Failed to negotiate FCM OAuth token: " + await res.text());
    }

    const data = await res.json();
    return { token: data.access_token, projectId: sa.project_id };
}
