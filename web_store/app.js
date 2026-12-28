import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.1.0/firebase-app.js';
import {
  getFirestore,
  collection,
  doc,
  onSnapshot,
  query,
} from 'https://www.gstatic.com/firebasejs/11.1.0/firebase-firestore.js';

// Same public Firebase Web configuration as lib/firebase_options.dart
const firebaseConfig = {
  apiKey: 'AIzaSyALaZG2ynZ6I8dxCxWFr6JDrSE2U88WcP4',
  authDomain: 'ecommerce69-5a7ad.firebaseapp.com',
  projectId: 'ecommerce69-5a7ad',
  storageBucket: 'ecommerce69-5a7ad.firebasestorage.app',
  messagingSenderId: '674234682496',
  appId: '1:674234682496:web:18fb0a878793d6038c6a65',
  measurementId: 'G-RQMGRF22WV',
};

// Optional fallback APK / Play Store URL if not set in Firestore `app_config/store.androidDownloadUrl`
const DEFAULT_APP_DOWNLOAD_URL = '';
const DEFAULT_APP_VERSION = 'v1.0.0';

const inrFormatter = new Intl.NumberFormat('en-IN', {
  style: 'currency',
  currency: 'INR',
  maximumFractionDigits: 0,
});
const formatINR = (inrAmount) =>
  inrFormatter.format(Math.round(Number(inrAmount) || 0));

const esc = (s = '') =>
  String(s).replace(
    /[&<>"']/g,
    (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])
  );

const prefersReducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
const isFinePointer = window.matchMedia('(hover: hover) and (pointer: fine)').matches;

const state = {
  storeName: 'SnapMart',
  androidDownloadUrl: DEFAULT_APP_DOWNLOAD_URL,
  appVersion: DEFAULT_APP_VERSION,
  supportEmail: '',
  products: [],
  reviews: [],
  productsLoaded: false,
  lastProductCount: 0,
  route: parseRoute(),
  toastHandle: null,
};

function isValidHttpUrl(raw = '') {
  try {
    const u = new URL(raw);
    return u.protocol === 'https:' || u.protocol === 'http:';
  } catch {
    return false;
  }
}

function getEffectiveDownloadUrl() {
  const candidate = (state.androidDownloadUrl || '').trim();
  return isValidHttpUrl(candidate) ? candidate : '';
}

function parseRoute() {
  const path = window.location.pathname.replace(/\/+$/, '') || '/';
  const prodMatch = path.match(/^\/product\/([^/?#]+)/);
  if (prodMatch) {
    return { type: 'product', productId: decodeURIComponent(prodMatch[1]) };
  }
  const params = new URLSearchParams(window.location.search);
  const queryProduct = params.get('product');
  if (queryProduct) {
    return { type: 'product', productId: queryProduct };
  }
  if (path === '/privacy' || path === '/terms' || path === '/support') {
    return { type: 'info', page: path.slice(1) };
  }
  return { type: 'home' };
}

function navigate(path) {
  window.history.pushState({}, '', path);
  state.route = parseRoute();
  window.scrollTo({ top: 0, behavior: 'smooth' });
  renderRoute();
}

function showToast(msg) {
  const el = document.getElementById('web-toast');
  el.textContent = msg;
  el.classList.add('show');
  clearTimeout(state.toastHandle);
  state.toastHandle = setTimeout(() => el.classList.remove('show'), 2600);
}

// ==================== SPRAY BURST CONFETTI FX ====================
const fxLayer = document.getElementById('fx-layer');
const sprayColors = ['#FF4D2D', '#FFD43B', '#00C4A7', '#7C5CFF', '#FFFFFF'];
function spawnSprayBurst(x, y, count = 16) {
  if (prefersReducedMotion || !fxLayer) return;
  for (let i = 0; i < count; i++) {
    const dot = document.createElement('span');
    dot.className = 'spray-dot';
    const angle = (Math.PI * 2 * i) / count + (Math.random() - 0.5) * 0.45;
    const dist = 36 + Math.random() * 68;
    const size = 6 + Math.random() * 7;
    dot.style.left = `${x}px`;
    dot.style.top = `${y}px`;
    dot.style.width = `${size}px`;
    dot.style.height = `${size}px`;
    dot.style.background = sprayColors[i % sprayColors.length];
    dot.style.setProperty('--dx', `${Math.cos(angle) * dist}px`);
    dot.style.setProperty('--dy', `${Math.sin(angle) * dist}px`);
    fxLayer.appendChild(dot);
    setTimeout(() => dot.remove(), 750);
  }
}

// ==================== MOTION ENGINE ====================
const scrollBar = document.getElementById('scroll-progress');
const siteHeader = document.getElementById('site-header');
const parallaxItems = Array.from(document.querySelectorAll('[data-parallax]'));
const navLinks = Array.from(document.querySelectorAll('.nav-link[data-scroll]'));
const watchedSections = navLinks
  .map((link) => ({ link, el: document.getElementById(link.dataset.scroll) }))
  .filter((x) => x.el);
let scrollTicking = false;

function updateActiveNav() {
  if (state.route.type !== 'home') {
    navLinks.forEach((l) => l.classList.remove('active'));
    return;
  }
  const offset = window.scrollY + 180;
  let current = null;
  for (const item of watchedSections) {
    if (item.el.offsetTop <= offset) current = item.link;
  }
  navLinks.forEach((l) => l.classList.toggle('active', l === current));
}

function updateScrollUI() {
  const y = window.scrollY;
  const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
  scrollBar.style.transform = `scaleX(${Math.min(1, Math.max(0, y / max))})`;
  siteHeader.classList.toggle('scrolled', y > 24);
  if (!prefersReducedMotion) {
    parallaxItems.forEach((el) => {
      const factor = parseFloat(el.dataset.parallax || '0');
      el.style.transform = `translate3d(0, ${(y * factor).toFixed(1)}px, 0)`;
    });
  }
  updateActiveNav();
  scrollTicking = false;
}

window.addEventListener(
  'scroll',
  () => {
    if (scrollTicking) return;
    scrollTicking = true;
    requestAnimationFrame(updateScrollUI);
  },
  { passive: true }
);
window.addEventListener(
  'resize',
  () => {
    if (scrollTicking) return;
    scrollTicking = true;
    requestAnimationFrame(updateScrollUI);
  },
  { passive: true }
);
updateActiveNav();

const revealObserver = new IntersectionObserver(
  (entries) => {
    entries.forEach((entry) => {
      if (entry.isIntersecting) {
        entry.target.classList.add('visible');
        revealObserver.unobserve(entry.target);
      }
    });
  },
  { threshold: 0.12, rootMargin: '0px 0px -30px 0px' }
);
function observeReveals() {
  document.querySelectorAll('.reveal:not(.visible), .steps-connector:not(.visible)').forEach((el) => {
    revealObserver.observe(el);
  });
}
observeReveals();

if (isFinePointer) {
  // Cursor spotlight on bento & step cards
  document.querySelectorAll('.spotlight').forEach((card) => {
    card.addEventListener('pointermove', (e) => {
      const r = card.getBoundingClientRect();
      card.style.setProperty('--mx', `${e.clientX - r.left}px`);
      card.style.setProperty('--my', `${e.clientY - r.top}px`);
    });
  });

  // Magnetic buttons
  document.querySelectorAll('.magnetic').forEach((btn) => {
    btn.addEventListener('pointermove', (e) => {
      if (prefersReducedMotion) return;
      const r = btn.getBoundingClientRect();
      const dx = (e.clientX - (r.left + r.width / 2)) * 0.14;
      const dy = (e.clientY - (r.top + r.height / 2)) * 0.18;
      btn.style.transform = `translate3d(${dx.toFixed(1)}px, ${dy.toFixed(1)}px, 0)`;
    });
    btn.addEventListener('pointerleave', () => {
      btn.style.transform = '';
    });
  });

  // 3D interactive phone tilt + specular glare
  const stage = document.getElementById('phone-stage');
  const phoneTilt = document.getElementById('phone-tilt');
  const phoneFrame = phoneTilt?.querySelector('.phone-frame');
  if (stage && phoneTilt && phoneFrame && !prefersReducedMotion) {
    let rafId = null;
    stage.addEventListener('pointermove', (e) => {
      if (rafId) cancelAnimationFrame(rafId);
      rafId = requestAnimationFrame(() => {
        const r = stage.getBoundingClientRect();
        const px = (e.clientX - r.left) / r.width;
        const py = (e.clientY - r.top) / r.height;
        const rotY = (px - 0.5) * 18;
        const rotX = (0.5 - py) * 14;
        phoneTilt.style.transform = `rotateX(${rotX.toFixed(2)}deg) rotateY(${rotY.toFixed(2)}deg)`;
        phoneFrame.style.setProperty('--gx', `${(px * 100).toFixed(1)}%`);
        phoneFrame.style.setProperty('--gy', `${(py * 100).toFixed(1)}%`);
      });
    });
    stage.addEventListener('pointerleave', () => {
      if (rafId) cancelAnimationFrame(rafId);
      phoneTilt.style.transform = 'rotateX(0deg) rotateY(0deg)';
    });
  }
}

// Live 5-step order tracking cycle inside phone
const trackingStages = [
  { title: 'Order Placed', sub: 'Step 1 of 5 • Verified by 2FA', pct: 20, active: 1 },
  { title: 'Packed with care', sub: 'Step 2 of 5 • Quality checked', pct: 40, active: 2 },
  { title: 'Shipped', sub: 'Step 3 of 5 • On the way', pct: 60, active: 3 },
  { title: 'Out for delivery', sub: 'Step 4 of 5 • Arriving today', pct: 80, active: 4 },
  { title: 'Delivered', sub: 'Step 5 of 5 • +55 pts earned', pct: 100, active: 5 },
];
let simIndex = 3;
function runTrackingPreview() {
  const titleEl = document.getElementById('sim-stage-title');
  const subEl = document.getElementById('sim-stage-sub');
  const fillEl = document.getElementById('sim-progress-fill');
  const dots = document.querySelectorAll('#sim-step-dots .step-dot');
  if (!titleEl || !subEl || !fillEl || prefersReducedMotion) return;

  setInterval(() => {
    simIndex = (simIndex + 1) % trackingStages.length;
    const s = trackingStages[simIndex];
    titleEl.classList.add('swap');
    subEl.classList.add('swap');
    fillEl.style.width = `${s.pct}%`;
    dots.forEach((d, idx) => d.classList.toggle('active', idx < s.active));
    setTimeout(() => {
      titleEl.textContent = s.title;
      subEl.textContent = s.sub;
      titleEl.classList.remove('swap');
      subEl.classList.remove('swap');
    }, 200);
  }, 2400);
}
runTrackingPreview();

function animateCount(el, from, to) {
  if (prefersReducedMotion || from === to) {
    el.textContent = `${to}`;
    return;
  }
  const start = performance.now();
  const dur = 650;
  function tick(now) {
    const t = Math.min(1, (now - start) / dur);
    const eased = 1 - Math.pow(1 - t, 3);
    el.textContent = `${Math.round(from + (to - from) * eased)}`;
    if (t < 1) requestAnimationFrame(tick);
  }
  requestAnimationFrame(tick);
}

// ==================== THEME & CONTROLS ====================
const savedTheme = localStorage.getItem('snapmart_web_theme') || 'light';
document.documentElement.dataset.theme = savedTheme;
const themeToggle = document.getElementById('theme-toggle');
const themeIcon = document.getElementById('theme-icon');
themeIcon.textContent = savedTheme === 'dark' ? '☀' : '☾';
themeToggle.addEventListener('click', (e) => {
  const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  document.documentElement.dataset.theme = next;
  localStorage.setItem('snapmart_web_theme', next);
  themeIcon.textContent = next === 'dark' ? '☀' : '☾';
  spawnSprayBurst(e.clientX, e.clientY, 10);
});

document.addEventListener('click', (e) => {
  const trigger = e.target.closest('.burst-trigger');
  if (trigger) spawnSprayBurst(e.clientX, e.clientY, 16);
});

function updateQrCode() {
  const qrImg = document.getElementById('download-qr');
  const fallback = document.getElementById('qr-fallback');
  const targetUrl = getEffectiveDownloadUrl() || `${window.location.origin}/`;
  qrImg.classList.remove('hidden');
  fallback.classList.add('hidden');
  qrImg.onerror = () => {
    qrImg.classList.add('hidden');
    fallback.classList.remove('hidden');
  };
  qrImg.src = `https://api.qrserver.com/v1/create-qr-code/?size=240x240&margin=6&data=${encodeURIComponent(targetUrl)}`;
}

// Modal
const modal = document.getElementById('info-modal');
const modalBackdrop = document.getElementById('modal-backdrop');
function openModal(title, html) {
  document.getElementById('modal-title').textContent = title;
  document.getElementById('modal-body').innerHTML = html;
  modal.classList.remove('hidden');
  modalBackdrop.classList.remove('hidden');
}
function closeModal() {
  modal.classList.add('hidden');
  modalBackdrop.classList.add('hidden');
}
document.getElementById('modal-close').addEventListener('click', closeModal);
modalBackdrop.addEventListener('click', closeModal);

function handleDownloadClick(e) {
  const url = getEffectiveDownloadUrl();
  if (url) {
    if (e && e.currentTarget && e.currentTarget.tagName === 'A') {
      e.currentTarget.href = url;
      e.currentTarget.target = '_blank';
      e.currentTarget.rel = 'noopener noreferrer';
      return;
    }
    window.open(url, '_blank', 'noopener,noreferrer');
    return;
  }
  if (e) e.preventDefault();
  const deepLink =
    state.route.type === 'product'
      ? `snapmart://product/${encodeURIComponent(state.route.productId)}`
      : 'snapmart://open';
  openModal(
    `Download ${state.storeName}`,
    `
      <p>The direct Android APK link hasn't been published yet.</p>
      <p>Once you upload an APK (for example to GitHub Releases or Google Play), paste the URL inside the app under <span class="modal-code">Profile → Storefront Settings → Android Download URL</span>, and every Download button here updates live.</p>
      <div class="modal-actions">
        <a href="${deepLink}" class="btn btn-primary btn-sm">Open in App Instead</a>
        <button type="button" class="btn btn-outline btn-sm" id="modal-copy-site">Copy Site Link</button>
      </div>
    `
  );
  const copyBtn = document.getElementById('modal-copy-site');
  if (copyBtn) {
    copyBtn.onclick = async () => {
      await copyText(`${window.location.origin}/`, 'Download link copied!');
    };
  }
}

function updateDownloadLinks() {
  const url = getEffectiveDownloadUrl();
  const label = document.getElementById('download-cta-label');
  const status = document.getElementById('download-status-text');
  const versionChip = document.getElementById('app-version-chip');

  versionChip.textContent = state.appVersion;
  if (url) {
    label.textContent = `Download Android App (${state.appVersion})`;
    status.textContent = `Tap below to get the latest ${state.storeName} Android release and start shopping in the app.`;
  } else {
    label.textContent = 'Download Android APK';
    status.textContent = `APK link coming soon — add it anytime from Admin Storefront Settings inside the ${state.storeName} app.`;
  }

  document.querySelectorAll('[data-action="download-app"]').forEach((el) => {
    if (el.tagName === 'A') {
      if (url) {
        el.href = url;
        el.target = '_blank';
        el.rel = 'noopener noreferrer';
      } else {
        el.href = '#download';
        el.removeAttribute('target');
        el.removeAttribute('rel');
      }
    }
  });
  updateQrCode();
}

async function copyText(text, successMsg) {
  try {
    await navigator.clipboard.writeText(text);
    showToast(successMsg);
  } catch {
    showToast('Copy failed — please copy manually.');
  }
}

async function shareLink({ title, text, url, fallbackMsg }) {
  if (navigator.share) {
    try {
      await navigator.share({ title, text, url });
      return;
    } catch {}
  }
  await copyText(url, fallbackMsg);
}

// Wire static controls
document.getElementById('brand-home').addEventListener('click', (e) => {
  e.preventDefault();
  navigate('/');
});
document.getElementById('dismiss-banner-btn').addEventListener('click', () => {
  document.getElementById('app-smart-banner').classList.add('hidden');
});
document.getElementById('share-app-btn').addEventListener('click', () => {
  shareLink({
    title: `${state.storeName} App`,
    text: `Download ${state.storeName} to browse products, place orders, and track deliveries live!`,
    url: `${window.location.origin}/`,
    fallbackMsg: 'App download link copied!',
  });
});
document.getElementById('copy-link-btn').addEventListener('click', () => {
  copyText(`${window.location.origin}/`, 'Website link copied!');
});
document.querySelectorAll('[data-action="download-app"]').forEach((el) => {
  el.addEventListener('click', handleDownloadClick);
});
document.querySelectorAll('[data-scroll]').forEach((el) => {
  el.addEventListener('click', (e) => {
    e.preventDefault();
    const targetId = el.dataset.scroll;
    if (state.route.type !== 'home') {
      navigate('/');
      setTimeout(() => {
        document.getElementById(targetId)?.scrollIntoView({ behavior: 'smooth' });
      }, 80);
    } else {
      document.getElementById(targetId)?.scrollIntoView({ behavior: 'smooth' });
    }
  });
});
document.querySelectorAll('[data-route]').forEach((el) => {
  el.addEventListener('click', (e) => {
    e.preventDefault();
    navigate(el.dataset.route);
  });
});
window.addEventListener('popstate', () => {
  state.route = parseRoute();
  renderRoute();
});

// Lightbox
const lightbox = document.getElementById('lightbox');
const lightboxImg = document.getElementById('lightbox-img');
function openLightbox(src) {
  lightboxImg.src = src;
  lightbox.classList.remove('hidden');
}
document.getElementById('lightbox-close').addEventListener('click', () => lightbox.classList.add('hidden'));
lightbox.addEventListener('click', (e) => {
  if (e.target === lightbox) lightbox.classList.add('hidden');
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') {
    if (!lightbox.classList.contains('hidden')) lightbox.classList.add('hidden');
    if (!modal.classList.contains('hidden')) closeModal();
  }
});

function productImgSrc(p) {
  if (p?.localImageBase64) return `data:image/jpeg;base64,${p.localImageBase64}`;
  return p?.imageUrl || 'https://placehold.co/600x600/f6f7f9/94a3b8?text=SnapMart';
}

function updateStoreBranding() {
  document.getElementById('store-name').textContent = state.storeName;
  document.getElementById('phone-store-name').textContent = state.storeName;
  document.getElementById('footer-store').textContent = `${state.storeName} App Hub`;
  const countChip = document.getElementById('catalog-count-chip');
  if (state.products.length > 0 && state.products.length !== state.lastProductCount) {
    animateCount(countChip, state.lastProductCount, state.products.length);
    state.lastProductCount = state.products.length;
  } else if (state.products.length === 0) {
    countChip.textContent = 'Live';
  }
}

// ==================== PRODUCT PREVIEW BRIDGE (/product/<id>) ====================
function renderProductPreview(productId) {
  const view = document.getElementById('product-view');
  const product = state.products.find((p) => p.id === productId);
  const banner = document.getElementById('app-smart-banner');
  const deepLink = `snapmart://product/${encodeURIComponent(productId)}`;

  banner.classList.remove('hidden');
  document.getElementById('open-app-btn').href = deepLink;

  if (!product) {
    view.innerHTML = state.productsLoaded
      ? `<div class="empty-state">
          <h2>Product not found</h2>
          <p class="muted">This item may have been removed or the link may be outdated.</p>
          <div class="detail-actions" style="justify-content:center;margin-top:16px;">
            <a href="${deepLink}" class="btn btn-primary btn-sm">Open in App</a>
            <button class="btn btn-outline btn-sm" id="back-home">← Back to Download Page</button>
          </div>
        </div>`
      : `<div class="empty-state">
          <h2>Loading product preview…</h2>
          <p class="muted">Fetching live details from ${esc(state.storeName)}.</p>
        </div>`;
    const back = view.querySelector('#back-home');
    if (back) back.onclick = () => navigate('/');
    return;
  }

  document.title = `${product.name} • ${formatINR(product.price)} | ${state.storeName}`;
  const gallery = product.localImageBase64
    ? [productImgSrc(product)]
    : [...new Set([product.imageUrl, ...(product.galleryUrls || [])].filter(Boolean))];
  const variants = product.variants?.length ? product.variants : [];
  let activeImg = gallery[0] || productImgSrc(product);
  const prodReviews = state.reviews.filter((r) => r.productId === product.id);
  const disc =
    product.originalPrice && product.originalPrice > product.price
      ? Math.round(((product.originalPrice - product.price) / product.originalPrice) * 100)
      : 0;
  const shareUrl = `${window.location.origin}/product/${encodeURIComponent(product.id)}`;
  const downloadUrl = getEffectiveDownloadUrl();

  view.innerHTML = `
    <div class="detail-back">
      <button id="back-btn" class="btn btn-outline btn-sm">← App Download Page</button>
      <span class="preview-pill">Preview Only • Buy in App</span>
    </div>
    <div class="detail-layout">
      <div>
        <div class="detail-stage"><img id="main-detail-img" src="${esc(activeImg)}" alt="${esc(product.name)}" /></div>
        ${
          gallery.length > 1
            ? `<div class="thumb-row">${gallery
                .map(
                  (u, i) =>
                    `<button class="thumb-btn ${i === 0 ? 'active' : ''}" data-src="${esc(u)}"><img src="${esc(u)}" alt="" /></button>`
                )
                .join('')}</div>`
            : ''
        }
      </div>
      <div>
        <div class="detail-brand">${esc(product.brand || state.storeName)} • ${esc(product.category || 'Featured')}</div>
        <h1 class="detail-title">${esc(product.name)}</h1>
        <div class="rating">★ ${(product.rating || 4.7).toFixed(1)} (${product.reviewCount || prodReviews.length} reviews)</div>
        <div class="detail-price-row">
          <span class="detail-price">${formatINR(product.price)}</span>
          ${disc > 0 ? `<span class="orig-price">${formatINR(product.originalPrice)}</span><span class="disc-badge">-${disc}%</span>` : ''}
        </div>
        <div class="stock-note ${product.stock > 0 ? '' : 'out'}">
          ${product.stock > 0 ? `● In stock (${product.stock} available)` : '● Currently out of stock'}
        </div>
        <p class="muted">${esc(product.description || '')}</p>
        ${
          variants.length
            ? `<div style="font-weight:800;font-size:.82rem;margin-top:14px;">Available Variants</div>
               <div class="variant-row">${variants.map((v) => `<span class="chip">${esc(v)}</span>`).join('')}</div>`
            : ''
        }
        <div class="app-only-box">
          <strong>Orders are placed in the ${esc(state.storeName)} app</strong>
          <span>Open this item directly in the app for checkout, promo codes, 2FA verification, rewards, and live delivery tracking.</span>
        </div>
        <div class="detail-actions">
          <a href="${deepLink}" class="btn btn-primary btn-lg btn-shimmer burst-trigger">Open in ${esc(state.storeName)} App</a>
          <a id="detail-download-btn" href="${downloadUrl || '#download'}" class="btn btn-secondary btn-lg burst-trigger">Download App to Buy</a>
          <button id="detail-share" class="btn btn-outline btn-lg" type="button">Share Link</button>
        </div>
      </div>
    </div>
    <div class="reviews-section">
      <h2 style="margin:0 0 6px;font-family:'Bricolage Grotesque',sans-serif;">Customer Reviews (${prodReviews.length})</h2>
      ${
        prodReviews.length
          ? prodReviews
              .map((r) => {
                const photos = [
                  ...new Set([...(r.photosBase64 || []), ...(r.photoBase64 ? [r.photoBase64] : [])].filter(Boolean)),
                ];
                return `
                  <div class="review-card">
                    <div class="review-head">
                      <strong>${esc(r.userName || 'Shopper')}</strong>
                      <span class="rating">${'★'.repeat(r.rating || 5)}</span>
                    </div>
                    <div>${esc(r.comment)}</div>
                    ${
                      photos.length
                        ? `<div class="review-photos">${photos
                            .map(
                              (b64) =>
                                `<div class="review-photo-frame"><img src="data:image/jpeg;base64,${b64}" alt="Review photo" /></div>`
                            )
                            .join('')}</div>`
                        : ''
                    }
                  </div>`;
              })
              .join('')
          : `<p class="muted">No reviews yet. Be the first to review in the ${esc(state.storeName)} app!</p>`
      }
    </div>`;

  const mainImg = view.querySelector('#main-detail-img');
  view.querySelector('#back-btn').onclick = () => navigate('/');
  mainImg.onclick = () => openLightbox(activeImg);
  view.querySelector('#detail-download-btn').addEventListener('click', handleDownloadClick);
  view.querySelectorAll('.thumb-btn').forEach((btn) => {
    btn.onclick = () => {
      const nextSrc = btn.dataset.src;
      if (nextSrc === activeImg) return;
      activeImg = nextSrc;
      mainImg.classList.add('fading');
      setTimeout(() => {
        mainImg.src = activeImg;
        mainImg.classList.remove('fading');
      }, 150);
      view.querySelectorAll('.thumb-btn').forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
    };
  });
  view.querySelector('#detail-share').onclick = () =>
    shareLink({
      title: product.name,
      text: `${product.name} (${formatINR(product.price)}) on ${state.storeName}`,
      url: shareUrl,
      fallbackMsg: 'Product link copied!',
    });
  view.querySelectorAll('.review-photo-frame img').forEach((img) => {
    img.onclick = () => openLightbox(img.src);
  });
}

// ==================== INFO PAGES ====================
function renderInfoPage(page) {
  const view = document.getElementById('info-view');
  const contactLine = state.supportEmail
    ? `Email us at <strong>${esc(state.supportEmail)}</strong>.`
    : `Use the <strong>24/7 Customer Support</strong> chat inside the ${esc(state.storeName)} app.`;

  const pages = {
    support: {
      eyebrow: 'Help Center',
      title: `${state.storeName} Support`,
      body: `
        <p>Need help with an order, delivery update, receipt, or 2FA OTP? ${contactLine}</p>
        <h3>Common Questions</h3>
        <ul>
          <li><strong>Where do I place orders?</strong> All shopping, checkout, promo codes, and order tracking happen inside the ${esc(state.storeName)} mobile app.</li>
          <li><strong>Why did a product link open this website?</strong> If you don't have the app installed yet, this website shows a preview and gives you a link to download it.</li>
          <li><strong>How do I download my invoice?</strong> Open the app → <em>Orders</em> → tap <em>Download Receipt</em>.</li>
        </ul>`,
    },
    privacy: {
      eyebrow: 'Legal',
      title: 'Privacy Policy',
      body: `
        <p>This website acts solely as a download hub and read-only product preview bridge for the ${esc(state.storeName)} mobile application.</p>
        <h3>Information on This Website</h3>
        <p>We do not collect payment information, passwords, or order details on the web. Theme preference is saved locally in your browser via <code>localStorage</code>.</p>
        <h3>Account &amp; Order Data</h3>
        <p>Account sign-in, addresses, orders, reviews, and optional 2FA verification are handled inside the ${esc(state.storeName)} app using Firebase Authentication and Cloud Firestore.</p>`,
    },
    terms: {
      eyebrow: 'Legal',
      title: 'Terms of Use',
      body: `
        <p>Prices and availability shown on product preview links are fetched live from the ${esc(state.storeName)} catalog for reference.</p>
        <h3>Orders &amp; Availability</h3>
        <p>Final pricing, promo eligibility, stock confirmation, taxes, and checkout verification occur exclusively inside the ${esc(state.storeName)} mobile application.</p>`,
    },
  };

  const p = pages[page] || pages.support;
  document.title = `${p.title} | ${state.storeName}`;
  view.innerHTML = `
    <div class="detail-back">
      <button id="info-back" class="btn btn-outline btn-sm">← Back to Download Page</button>
    </div>
    <article class="info-card">
      <span class="section-eyebrow">${esc(p.eyebrow)}</span>
      <h1>${esc(p.title)}</h1>
      ${p.body}
    </article>`;
  view.querySelector('#info-back').onclick = () => navigate('/');
}

function renderRoute() {
  const landing = document.getElementById('landing-view');
  const product = document.getElementById('product-view');
  const info = document.getElementById('info-view');
  const banner = document.getElementById('app-smart-banner');

  landing.classList.add('hidden');
  product.classList.add('hidden');
  info.classList.add('hidden');
  banner.classList.add('hidden');

  if (state.route.type === 'product') {
    product.classList.remove('hidden');
    renderProductPreview(state.route.productId);
  } else if (state.route.type === 'info') {
    info.classList.remove('hidden');
    renderInfoPage(state.route.page);
  } else {
    document.title = `${state.storeName} — Download the Mobile App`;
    landing.classList.remove('hidden');
    observeReveals();
  }
}

// ==================== FIREBASE LIVE LISTENERS ====================
const app = initializeApp(firebaseConfig);
const db = getFirestore(app);

onSnapshot(doc(db, 'app_config', 'store'), (snap) => {
  if (!snap.exists()) return;
  const d = snap.data();
  if (d.storeName) state.storeName = d.storeName;
  if (typeof d.androidDownloadUrl === 'string') {
    state.androidDownloadUrl = d.androidDownloadUrl.trim();
  }
  if (typeof d.androidAppVersion === 'string' && d.androidAppVersion.trim()) {
    state.appVersion = d.androidAppVersion.trim();
  }
  if (typeof d.supportEmail === 'string') {
    state.supportEmail = d.supportEmail.trim();
  }
  updateStoreBranding();
  updateDownloadLinks();
  if (state.route.type !== 'home') renderRoute();
});

onSnapshot(collection(db, 'products'), (snap) => {
  state.products = snap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .filter((p) => !p.approvalStatus || p.approvalStatus === 'approved');
  state.productsLoaded = true;
  updateStoreBranding();
  if (state.route.type === 'product') renderProductPreview(state.route.productId);
});

onSnapshot(query(collection(db, 'reviews')), (snap) => {
  state.reviews = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
  if (state.route.type === 'product') renderProductPreview(state.route.productId);
});

updateStoreBranding();
updateDownloadLinks();
renderRoute();
