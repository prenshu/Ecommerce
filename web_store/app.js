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

const INR_RATE = 84;
const inrFormatter = new Intl.NumberFormat('en-IN', {
  style: 'currency',
  currency: 'INR',
  maximumFractionDigits: 0,
});
const formatINR = (usdAmount) => inrFormatter.format(Math.round((Number(usdAmount) || 0) * INR_RATE));

const esc = (s = '') =>
  String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const state = {
  storeName: 'SnapMart',
  freeShippingUsd: 75,
  products: [],
  banners: [],
  promos: [],
  reviews: [],
  category: 'All',
  query: '',
  sort: 'featured',
  heroIdx: 0,
  cart: loadCart(),
  activeProductId: parseProductRoute(),
  promoTimerHandle: null,
  heroTimerHandle: null,
  toastHandle: null,
};

function loadCart() {
  try { return JSON.parse(localStorage.getItem('snapmart_web_cart') || '[]'); }
  catch { return []; }
}
function saveCart() {
  localStorage.setItem('snapmart_web_cart', JSON.stringify(state.cart));
}
function parseProductRoute() {
  const pathMatch = window.location.pathname.match(/^\/product\/([^/?#]+)/);
  if (pathMatch) return decodeURIComponent(pathMatch[1]);
  const params = new URLSearchParams(window.location.search);
  return params.get('product') || null;
}

// Theme initialization
const savedTheme = localStorage.getItem('snapmart_web_theme') || 'light';
document.documentElement.dataset.theme = savedTheme;
const themeToggle = document.getElementById('theme-toggle');
themeToggle.textContent = savedTheme === 'dark' ? '☀' : '☾';
themeToggle.addEventListener('click', () => {
  const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  document.documentElement.dataset.theme = next;
  localStorage.setItem('snapmart_web_theme', next);
  themeToggle.textContent = next === 'dark' ? '☀' : '☾';
});

// Reveal on scroll observer
const observer = new IntersectionObserver(
  (entries) => entries.forEach((e) => e.isIntersecting && e.target.classList.add('visible')),
  { threshold: 0.08 }
);
document.querySelectorAll('.reveal').forEach((el) => observer.observe(el));

// Smart banner
document.getElementById('dismiss-banner-btn').addEventListener('click', () => {
  document.getElementById('app-smart-banner').classList.add('hidden');
});

// Search (hides category chips while typing — matches Flutter app!)
const searchInput = document.getElementById('search-input');
const searchClear = document.getElementById('search-clear');
searchInput.addEventListener('input', () => {
  state.query = searchInput.value;
  searchClear.classList.toggle('hidden', !state.query);
  if (state.activeProductId) navigateHome();
  renderCategories();
  renderProducts();
});
searchClear.addEventListener('click', () => {
  searchInput.value = '';
  state.query = '';
  searchClear.classList.add('hidden');
  renderCategories();
  renderProducts();
});
document.getElementById('sort-select').addEventListener('change', (e) => {
  state.sort = e.target.value;
  renderProducts();
});
document.getElementById('empty-reset').addEventListener('click', () => {
  searchInput.value = '';
  state.query = '';
  state.category = 'All';
  searchClear.classList.add('hidden');
  renderCategories();
  renderProducts();
});
document.getElementById('brand-home').addEventListener('click', (e) => {
  e.preventDefault();
  navigateHome();
});

// Browser back button clears search on home or exits product detail
window.addEventListener('popstate', () => {
  state.activeProductId = parseProductRoute();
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

// Cart Drawer
const cartDrawer = document.getElementById('cart-drawer');
const cartBackdrop = document.getElementById('cart-backdrop');
function openCart() {
  renderCart();
  cartDrawer.classList.add('open');
  cartBackdrop.classList.remove('hidden');
}
function closeCart() {
  cartDrawer.classList.remove('open');
  cartBackdrop.classList.add('hidden');
}
document.getElementById('cart-toggle').addEventListener('click', openCart);
document.getElementById('cart-close').addEventListener('click', closeCart);
cartBackdrop.addEventListener('click', closeCart);
document.getElementById('toast-view-cart').addEventListener('click', () => {
  document.getElementById('cart-toast').classList.remove('show');
  openCart();
});

function showAddToCartToast(product, variant, qty) {
  const img = productImgSrc(product);
  document.getElementById('toast-img').src = img;
  document.getElementById('toast-title').textContent = product.name;
  document.getElementById('toast-meta').textContent = `${variant} • Qty ${qty} • ${formatINR(product.price * qty)}`;
  const toast = document.getElementById('cart-toast');
  toast.classList.add('show');
  clearTimeout(state.toastHandle);
  state.toastHandle = setTimeout(() => toast.classList.remove('show'), 3200);
}

function addToCart(product, variant, qty = 1) {
  if (!product || product.stock <= 0) return;
  const v = variant || (product.variants?.[0] || 'Standard');
  const existing = state.cart.find((i) => i.id === product.id && i.variant === v);
  if (existing) existing.qty = Math.min(product.stock, existing.qty + qty);
  else state.cart.push({ id: product.id, variant: v, qty: Math.min(product.stock, qty), snapshot: product });
  saveCart();
  updateCartBadge();
  showAddToCartToast(product, v, qty);
}

function updateCartBadge() {
  const total = state.cart.reduce((s, i) => s + i.qty, 0);
  document.getElementById('cart-badge').textContent = total;
  document.getElementById('drawer-count').textContent = total > 0 ? `(${total})` : '';
}

function renderCart() {
  const wrap = document.getElementById('cart-items');
  let subtotalUsd = 0;
  if (!state.cart.length) {
    wrap.innerHTML = `<div class="empty-state"><p class="muted">Your bag is empty.</p></div>`;
  } else {
    wrap.innerHTML = state.cart.map((item, idx) => {
      const p = state.products.find((x) => x.id === item.id) || item.snapshot;
      subtotalUsd += (p.price || 0) * item.qty;
      return `
        <div class="cart-item">
          <img src="${esc(productImgSrc(p))}" alt="${esc(p.name)}" />
          <div style="flex:1;min-width:0;">
            <div style="font-weight:800;font-size:.9rem;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${esc(p.name)}</div>
            <div class="muted" style="font-size:.78rem;">${esc(item.variant)} • ${formatINR(p.price)}</div>
            <div class="qty-row">
              <button class="qty-btn" data-act="dec" data-idx="${idx}">−</button>
              <strong>${item.qty}</strong>
              <button class="qty-btn" data-act="inc" data-idx="${idx}">+</button>
            </div>
          </div>
          <strong>${formatINR((p.price || 0) * item.qty)}</strong>
        </div>`;
    }).join('');
    wrap.querySelectorAll('.qty-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const i = Number(btn.dataset.idx);
        if (btn.dataset.act === 'inc') state.cart[i].qty += 1;
        else state.cart[i].qty -= 1;
        if (state.cart[i].qty <= 0) state.cart.splice(i, 1);
        saveCart();
        updateCartBadge();
        renderCart();
      });
    });
  }
  document.getElementById('cart-subtotal').textContent = formatINR(subtotalUsd);
  const pct = Math.min(100, (subtotalUsd / state.freeShippingUsd) * 100);
  document.getElementById('shipping-bar').style.width = `${pct}%`;
  document.getElementById('shipping-text').textContent =
    subtotalUsd >= state.freeShippingUsd
      ? '🎉 You unlocked FREE express shipping!'
      : `Add ${formatINR(state.freeShippingUsd - subtotalUsd)} more for FREE shipping`;
}

function productImgSrc(p) {
  if (p?.localImageBase64) return `data:image/jpeg;base64,${p.localImageBase64}`;
  return p?.imageUrl || 'https://placehold.co/600x600/f6f7f9/94a3b8?text=SnapMart';
}

function navigateToProduct(id) {
  state.activeProductId = id;
  window.history.pushState({}, '', `/product/${encodeURIComponent(id)}`);
  window.scrollTo({ top: 0, behavior: 'smooth' });
  renderRoute();
}

function navigateHome() {
  state.activeProductId = null;
  window.history.pushState({}, '', '/');
  renderRoute();
}

function renderHero() {
  const activeBanners = state.banners.filter((b) => b.isActive).sort((a, b) => (a.orderIndex || 0) - (b.orderIndex || 0));
  const featured = state.products.filter((p) => p.isFeatured);
  const slides = activeBanners.length
    ? activeBanners.map((b) => ({
        badge: b.badge || '⚡ Featured',
        title: b.title || state.storeName,
        subtitle: b.subtitle || '',
        img: b.imageUrl || '',
        action: () => {
          if (b.targetProductId) navigateToProduct(b.targetProductId);
          else if (b.targetCategory) { state.category = b.targetCategory; renderCategories(); renderProducts(); }
        },
      }))
    : featured.slice(0, 5).map((p) => ({
        badge: `⚡ ${p.deliveryTag || 'Fast Delivery'}`,
        title: p.name,
        subtitle: `${p.brand} • ${formatINR(p.price)}`,
        img: productImgSrc(p),
        action: () => navigateToProduct(p.id),
      }));

  if (!slides.length) return;
  state.heroIdx = state.heroIdx % slides.length;
  const s = slides[state.heroIdx];
  document.getElementById('hero-badge').textContent = s.badge;
  document.getElementById('hero-title').textContent = s.title;
  document.getElementById('hero-subtitle').textContent = s.subtitle;
  document.getElementById('hero-img').src = s.img;
  document.getElementById('hero-cta').onclick = s.action;

  const dots = document.getElementById('hero-dots');
  dots.innerHTML = slides.map((_, i) => `<button class="hero-dot ${i === state.heroIdx ? 'active' : ''}" aria-label="Slide ${i + 1}"></button>`).join('');
  dots.querySelectorAll('.hero-dot').forEach((d, i) => d.addEventListener('click', () => { state.heroIdx = i; renderHero(); }));

  clearInterval(state.heroTimerHandle);
  if (slides.length > 1) {
    state.heroTimerHandle = setInterval(() => {
      state.heroIdx = (state.heroIdx + 1) % slides.length;
      renderHero();
    }, 5200);
  }
}

function renderPromo() {
  const now = Date.now();
  const valid = state.promos.filter((p) => p.isActive && (!p.expiresAt || new Date(p.expiresAt).getTime() > now));
  const flash = valid.find((p) => p.isFlashBanner) || valid[0];
  const bar = document.getElementById('promo-bar');
  clearInterval(state.promoTimerHandle);
  if (!flash) { bar.classList.add('hidden'); return; }
  bar.classList.remove('hidden');
  document.getElementById('promo-title').textContent = flash.title || 'Flash Deal';
  const offLabel = flash.discountType === 'percent' ? `${flash.value}% OFF` : `${formatINR(flash.value)} OFF`;
  document.getElementById('promo-desc').textContent = `Use code ${flash.code} for ${offLabel}`;
  document.getElementById('promo-copy').onclick = async () => {
    await navigator.clipboard.writeText(flash.code);
    document.getElementById('promo-copy').textContent = 'Copied ✓';
    setTimeout(() => (document.getElementById('promo-copy').textContent = 'Copy Code'), 1800);
  };
  const tick = () => {
    if (!flash.expiresAt) return;
    const diff = Math.max(0, new Date(flash.expiresAt).getTime() - Date.now());
    const h = String(Math.floor(diff / 3600000)).padStart(2, '0');
    const m = String(Math.floor((diff % 3600000) / 60000)).padStart(2, '0');
    const s = String(Math.floor((diff % 60000) / 1000)).padStart(2, '0');
    document.getElementById('promo-timer').textContent = `${h}:${m}:${s}`;
  };
  tick();
  state.promoTimerHandle = setInterval(tick, 1000);
}

function renderCategories() {
  const wrap = document.getElementById('category-chips');
  if (state.query.trim()) {
    wrap.classList.add('hidden');
    return;
  }
  wrap.classList.remove('hidden');
  const cats = ['All', ...new Set(state.products.map((p) => p.category).filter(Boolean))];
  wrap.innerHTML = cats.map((c) => `<button class="chip ${c === state.category ? 'active' : ''}">${esc(c)}</button>`).join('');
  wrap.querySelectorAll('.chip').forEach((btn, i) => {
    btn.addEventListener('click', () => {
      state.category = cats[i];
      renderCategories();
      renderProducts();
    });
  });
}

function renderProducts() {
  const grid = document.getElementById('product-grid');
  const empty = document.getElementById('empty-state');
  const q = state.query.trim().toLowerCase();

  let list = state.products.filter((p) => {
    if (!q && state.category !== 'All' && p.category !== state.category) return false;
    if (!q) return true;
    const hay = `${p.name} ${p.brand} ${p.category} ${p.description} ${(p.tags || []).join(' ')}`.toLowerCase();
    return q.split(/\s+/).every((tok) => hay.includes(tok));
  });

  if (state.sort === 'price-asc') list.sort((a, b) => a.price - b.price);
  else if (state.sort === 'price-desc') list.sort((a, b) => b.price - a.price);
  else if (state.sort === 'rating') list.sort((a, b) => (b.rating || 0) - (a.rating || 0));

  if (!list.length) {
    grid.innerHTML = '';
    empty.classList.remove('hidden');
    return;
  }
  empty.classList.add('hidden');
  grid.innerHTML = list.map((p) => {
    const disc = p.originalPrice && p.originalPrice > p.price
      ? Math.round(((p.originalPrice - p.price) / p.originalPrice) * 100)
      : 0;
    return `
      <article class="product-card glass" data-id="${esc(p.id)}">
        <div class="card-img-wrap">
          <img src="${esc(productImgSrc(p))}" alt="${esc(p.name)}" loading="lazy" />
          <span class="pill-tag">⚡ ${esc(p.deliveryTag || 'Fast')}</span>
          ${disc > 0 ? `<span class="discount-tag">-${disc}%</span>` : ''}
        </div>
        <div class="card-meta-row">
          <span>${esc(p.brand || 'SnapMart')}</span>
          <span class="rating">★ ${(p.rating || 4.7).toFixed(1)}</span>
        </div>
        <h3 class="card-title">${esc(p.name)}</h3>
        <div class="card-footer">
          <div>
            <span class="price">${formatINR(p.price)}</span>
            ${disc > 0 ? `<span class="orig-price">${formatINR(p.originalPrice)}</span>` : ''}
          </div>
          <button class="btn btn-primary btn-sm add-btn" ${p.stock <= 0 ? 'disabled' : ''}>
            ${p.stock > 0 ? 'Add' : 'Out'}
          </button>
        </div>
      </article>`;
  }).join('');

  grid.querySelectorAll('.product-card').forEach((card) => {
    const prod = state.products.find((x) => x.id === card.dataset.id);
    card.addEventListener('click', (e) => {
      if (e.target.closest('.add-btn')) {
        e.stopPropagation();
        addToCart(prod);
        return;
      }
      navigateToProduct(prod.id);
    });
  });
}

function renderProductDetail(productId) {
  const view = document.getElementById('product-view');
  const product = state.products.find((p) => p.id === productId);
  const banner = document.getElementById('app-smart-banner');
  const deepLink = `snapmart://product/${encodeURIComponent(productId)}`;
  banner.classList.remove('hidden');
  document.getElementById('open-app-btn').href = deepLink;
  document.getElementById('checkout-app-link').href = deepLink;

  if (!product) {
    view.innerHTML = `<div class="empty-state glass"><h3>Loading product...</h3><p class="muted">Fetching live details from SnapMart.</p><button class="btn btn-glass btn-sm" id="back-home">← Back to Store</button></div>`;
    view.querySelector('#back-home').onclick = navigateHome;
    return;
  }

  document.title = `${product.name} • ${formatINR(product.price)} | ${state.storeName}`;
  const gallery = product.localImageBase64
    ? [productImgSrc(product)]
    : [...new Set([product.imageUrl, ...(product.galleryUrls || [])].filter(Boolean))];
  const variants = product.variants?.length ? product.variants : ['Standard'];
  let activeVariant = variants[0];
  let activeImg = gallery[0] || productImgSrc(product);
  const prodReviews = state.reviews.filter((r) => r.productId === product.id);
  const shareUrl = `${window.location.origin}/product/${encodeURIComponent(product.id)}`;

  view.innerHTML = `
    <div class="detail-back">
      <button id="back-btn" class="btn btn-glass btn-sm">← Back to Store</button>
    </div>
    <div class="detail-layout glass">
      <div>
        <div class="detail-stage"><img id="main-detail-img" src="${esc(activeImg)}" alt="${esc(product.name)}" /></div>
        ${gallery.length > 1 ? `<div class="thumb-row">${gallery.map((u, i) => `<button class="thumb-btn ${i === 0 ? 'active' : ''}" data-src="${esc(u)}"><img src="${esc(u)}" alt="" /></button>`).join('')}</div>` : ''}
      </div>
      <div>
        <div class="detail-brand">${esc(product.brand || state.storeName)} • ${esc(product.category)}</div>
        <h1 class="detail-title">${esc(product.name)}</h1>
        <div class="rating" style="font-size:.95rem;">★ ${(product.rating || 4.7).toFixed(1)} (${product.reviewCount || prodReviews.length} reviews)</div>
        <div class="detail-price-row">
          <span class="detail-price">${formatINR(product.price)}</span>
          ${product.originalPrice && product.originalPrice > product.price ? `<span class="orig-price" style="font-size:1.05rem;">${formatINR(product.originalPrice)}</span>` : ''}
        </div>
        <p class="muted" style="line-height:1.6;">${esc(product.description)}</p>
        <div style="font-weight:800;font-size:.82rem;margin-top:16px;">Select Variant</div>
        <div class="variant-row">
          ${variants.map((v, i) => `<button class="chip ${i === 0 ? 'active' : ''}" data-variant="${esc(v)}">${esc(v)}</button>`).join('')}
        </div>
        <div class="detail-actions">
          <button id="detail-add" class="btn btn-primary" ${product.stock <= 0 ? 'disabled' : ''}>${product.stock > 0 ? 'Add to Bag' : 'Out of Stock'}</button>
          <a href="${deepLink}" class="btn btn-glass">Open in App</a>
          <button id="detail-share" class="btn btn-glass">Share Link</button>
        </div>
      </div>
    </div>
    <div class="reviews-section glass">
      <h2 style="margin:0 0 6px;">Customer Reviews (${prodReviews.length})</h2>
      ${prodReviews.length ? prodReviews.map((r) => {
        const photos = [...new Set([...(r.photosBase64 || []), ...(r.photoBase64 ? [r.photoBase64] : [])].filter(Boolean))];
        return `
          <div class="review-card">
            <div class="review-head">
              <strong>${esc(r.userName || 'Shopper')}</strong>
              <span class="rating">${'★'.repeat(r.rating || 5)}</span>
            </div>
            <div>${esc(r.comment)}</div>
            ${photos.length ? `<div class="review-photos">${photos.map((b64) => `<div class="review-photo-frame"><img src="data:image/jpeg;base64,${b64}" alt="Review photo" /></div>`).join('')}</div>` : ''}
          </div>`;
      }).join('') : `<p class="muted">No reviews yet. Be the first to review in the SnapMart app!</p>`}
    </div>`;

  view.querySelector('#back-btn').onclick = navigateHome;
  view.querySelector('#main-detail-img').onclick = () => openLightbox(activeImg);
  view.querySelectorAll('.thumb-btn').forEach((btn) => {
    btn.onclick = () => {
      activeImg = btn.dataset.src;
      view.querySelector('#main-detail-img').src = activeImg;
      view.querySelectorAll('.thumb-btn').forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
    };
  });
  view.querySelectorAll('[data-variant]').forEach((btn) => {
    btn.onclick = () => {
      activeVariant = btn.dataset.variant;
      view.querySelectorAll('[data-variant]').forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
    };
  });
  view.querySelector('#detail-add').onclick = () => addToCart(product, activeVariant, 1);
  view.querySelector('#detail-share').onclick = async () => {
    if (navigator.share) {
      try {
        await navigator.share({ title: product.name, text: `${product.name} (${formatINR(product.price)}) on ${state.storeName}`, url: shareUrl });
        return;
      } catch {}
    }
    await navigator.clipboard.writeText(shareUrl);
    view.querySelector('#detail-share').textContent = 'Link Copied ✓';
    setTimeout(() => (view.querySelector('#detail-share').textContent = 'Share Link'), 1800);
  };
  view.querySelectorAll('.review-photo-frame img').forEach((img) => {
    img.onclick = () => openLightbox(img.src);
  });
}

function renderRoute() {
  const storeView = document.getElementById('store-view');
  const productView = document.getElementById('product-view');
  if (state.activeProductId) {
    storeView.classList.add('hidden');
    productView.classList.remove('hidden');
    renderProductDetail(state.activeProductId);
  } else {
    document.title = `${state.storeName} — Fast Indian Shopping`;
    productView.classList.add('hidden');
    storeView.classList.remove('hidden');
    renderHero();
    renderPromo();
    renderCategories();
    renderProducts();
  }
}

// Initialize Firebase live listeners
const app = initializeApp(firebaseConfig);
const db = getFirestore(app);

onSnapshot(doc(db, 'app_config', 'store'), (snap) => {
  if (!snap.exists()) return;
  const d = snap.data();
  if (d.storeName) {
    state.storeName = d.storeName;
    document.getElementById('store-name').textContent = d.storeName;
    document.getElementById('footer-store').textContent = `${d.storeName} India`;
  }
  if (typeof d.freeShippingThreshold === 'number') state.freeShippingUsd = d.freeShippingThreshold;
});

onSnapshot(collection(db, 'products'), (snap) => {
  state.products = snap.docs.map((d) => ({ id: d.id, ...d.data() }))
    .sort((a, b) => String(b.createdAt || '').localeCompare(String(a.createdAt || '')));
  renderRoute();
});

onSnapshot(collection(db, 'banners'), (snap) => {
  state.banners = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
  if (!state.activeProductId) renderHero();
});

onSnapshot(collection(db, 'promos'), (snap) => {
  state.promos = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
  if (!state.activeProductId) renderPromo();
});

onSnapshot(query(collection(db, 'reviews')), (snap) => {
  state.reviews = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
  if (state.activeProductId) renderProductDetail(state.activeProductId);
});

updateCartBadge();
renderRoute();
