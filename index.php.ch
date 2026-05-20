<?php
/**
 * Image Pro v2.2 - Ultra-Fast Professional Image Downloader
 * Bing Images Only | Pagination Support | Professional UI
 */

error_reporting(E_ALL);
ini_set('display_errors', 0);

// Get visitor count via API
$visitors = 0;
$json_response = @file_get_contents('total_user.php?action=get');
if ($json_response) {
    $data = json_decode($json_response, true);
    $visitors = $data['count'] ?? 0;
}

// Handle direct download
if (isset($_GET['download'])) {
    $image_url = base64_decode($_GET['download']);
    
    if (filter_var($image_url, FILTER_VALIDATE_URL) && strpos($image_url, 'http') === 0) {
        $ch = curl_init();
        curl_setopt($ch, CURLOPT_URL, $image_url);
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_FOLLOWLOCATION, true);
        curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
        curl_setopt($ch, CURLOPT_USERAGENT, 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36');
        curl_setopt($ch, CURLOPT_TIMEOUT, 30);
        curl_setopt($ch, CURLOPT_CONNECTTIMEOUT, 10);
        
        $image_data = curl_exec($ch);
        $http_code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        
        if ($http_code === 200 && $image_data) {
            $path = parse_url($image_url, PHP_URL_PATH);
            $ext = pathinfo($path, PATHINFO_EXTENSION) ?: 'jpg';
            if (!in_array(strtolower($ext), ['jpg', 'jpeg', 'png', 'gif', 'webp'])) $ext = 'jpg';
            
            header('Content-Type: image/' . ($ext === 'jpg' ? 'jpeg' : $ext));
            header('Content-Disposition: attachment; filename="img_' . time() . '.' . $ext . '"');
            echo $image_data;
            exit;
        }
    }
    http_response_code(404);
    exit('Failed to download image.');
}

// Increment visitor count
@file_get_contents('total_user.php?action=increment');

$query = isset($_GET['q']) ? trim($_GET['q']) : '';
$page = isset($_GET['page']) ? max(1, (int)$_GET['page']) : 1;
$images = [];
$total_images = 0;
$images_per_page = 30;

if (!empty($query)) {
    $images_data = fetchBingImages($query, $page);
    $images = $images_data['images'];
    $total_images = $images_data['total'];
}

function fetchBingImages($query, $page = 1) {
    $results = [];
    $total = 0;
    
    // Calculate offset for pagination
    $offset = ($page - 1) * 30;
    
    // Fetch from Bing Images with pagination
    $bing_url = "https://www.bing.com/images/search?q=" . urlencode($query) . "&first=" . ($offset + 1);
    $html = request($bing_url);
    
    if ($html) {
        preg_match_all('/m="{([^"]*)}"/', $html, $matches);
        
        foreach ($matches[1] as $match) {
            $json = html_entity_decode('{' . $match . '}');
            $data = json_decode($json, true);
            
            if (isset($data['murl']) && !empty($data['murl'])) {
                // Filter for quality images
                $title = strip_tags($data['t'] ?? 'Image');
                if (strlen($title) > 3) { // Only include images with meaningful titles
                    $results[] = [
                        'thumb' => $data['turl'] ?? $data['murl'],
                        'full' => $data['murl'],
                        'title' => $title,
                        'source' => 'Bing',
                        'width' => $data['w'] ?? 0,
                        'height' => $data['h'] ?? 0
                    ];
                }
            }
            
            if (count($results) >= 30) break;
        }
        
        // Try to get total count from Bing (approximate)
        if (preg_match('/About ([\d,]+) results/', $html, $match)) {
            $total = (int)str_replace(',', '', $match[1]);
        } else {
            $total = count($results) > 0 ? count($results) * ($page + 1) : 0;
        }
    }
    
    return [
        'images' => $results,
        'total' => $total
    ];
}

function request($url) {
    $ch = curl_init();
    curl_setopt($ch, CURLOPT_URL, $url);
    curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
    curl_setopt($ch, CURLOPT_FOLLOWLOCATION, true);
    curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
    curl_setopt($ch, CURLOPT_USERAGENT, 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36');
    curl_setopt($ch, CURLOPT_TIMEOUT, 10);
    curl_setopt($ch, CURLOPT_CONNECTTIMEOUT, 5);
    
    $res = curl_exec($ch);
    curl_close($ch);
    
    return $res;
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="description" content="Download high-quality images from Bing instantly. Fast, professional image downloader.">
    <meta name="theme-color" content="#2563eb">
    <title>ImagePro - Fast Image Downloader</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <style>
        :root {
            --primary: #1e293b;
            --accent: #2563eb;
            --accent-dark: #1d4ed8;
            --bg: #f8fafc;
            --card-bg: #ffffff;
            --text: #0f172a;
            --text-muted: #64748b;
            --border: #e2e8f0;
            --radius: 8px;
            --shadow: 0 1px 2px rgba(0, 0, 0, 0.05);
            --shadow-md: 0 4px 6px rgba(0, 0, 0, 0.07);
        }

        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        html {
            scroll-behavior: smooth;
        }

        body {
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
            background: var(--bg);
            color: var(--text);
            line-height: 1.5;
            -webkit-font-smoothing: antialiased;
            text-rendering: optimizeLegibility;
            overflow-x: hidden;
            min-height: 100vh;
            display: flex;
            flex-direction: column;
        }

        header {
            background: var(--card-bg);
            border-bottom: 1px solid var(--border);
            padding: 0.75rem 1rem;
            display: flex;
            justify-content: space-between;
            align-items: center;
            position: sticky;
            top: 0;
            z-index: 50;
            box-shadow: var(--shadow);
        }

        .logo {
            font-weight: 700;
            font-size: 1.1rem;
            color: var(--accent);
            display: flex;
            align-items: center;
            gap: 0.4rem;
            text-decoration: none;
            transition: all 0.2s;
        }

        .logo:hover {
            color: var(--accent-dark);
            transform: translateX(2px);
        }

        .logo svg {
            width: 24px;
            height: 24px;
            stroke: currentColor;
            stroke-width: 2.5;
        }

        .stats {
            font-size: 0.75rem;
            font-weight: 600;
            color: var(--text-muted);
            background: #f1f5f9;
            padding: 0.35rem 0.75rem;
            border-radius: 100px;
            border: 1px solid var(--border);
            display: flex;
            align-items: center;
            gap: 0.3rem;
        }

        main {
            flex: 1;
        }

        .main-container {
            max-width: 1100px;
            margin: 0 auto;
            padding: 1.25rem;
        }

        .search-box {
            max-width: 650px;
            margin: 0 auto 1.5rem;
        }

        .search-form {
            display: flex;
            background: var(--card-bg);
            border: 1px solid var(--border);
            border-radius: var(--radius);
            padding: 3px;
            box-shadow: var(--shadow-md);
            transition: all 0.2s;
        }

        .search-form:focus-within {
            border-color: var(--accent);
            box-shadow: 0 0 0 3px rgba(37, 99, 235, 0.1), var(--shadow-md);
        }

        .search-form input {
            flex: 1;
            border: none;
            padding: 0.65rem 1rem;
            font-size: 0.95rem;
            outline: none;
            background: transparent;
            font-family: inherit;
            color: var(--text);
        }

        .search-form input::placeholder {
            color: var(--text-muted);
        }

        .search-form button {
            background: var(--accent);
            color: white;
            border: none;
            padding: 0.65rem 1.2rem;
            border-radius: calc(var(--radius) - 1px);
            font-weight: 600;
            font-size: 0.85rem;
            cursor: pointer;
            transition: all 0.2s;
            font-family: inherit;
        }

        .search-form button:hover {
            background: var(--accent-dark);
            transform: translateY(-1px);
        }

        .search-form button:active {
            transform: translateY(0);
        }

        .grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(180px, 1fr));
            gap: 1rem;
        }

        .card {
            background: var(--card-bg);
            border-radius: var(--radius);
            overflow: hidden;
            border: 1px solid var(--border);
            transition: all 0.2s;
            display: flex;
            flex-direction: column;
            height: 100%;
            box-shadow: var(--shadow);
        }

        .card:hover {
            transform: translateY(-4px);
            box-shadow: var(--shadow-md);
            border-color: var(--accent);
        }

        .img-container {
            aspect-ratio: 4/3;
            background: linear-gradient(135deg, #f1f5f9 0%, #e2e8f0 100%);
            overflow: hidden;
            position: relative;
            flex-shrink: 0;
        }

        .img-container img {
            width: 100%;
            height: 100%;
            object-fit: cover;
            transition: transform 0.3s;
            display: block;
        }

        .card:hover .img-container img {
            transform: scale(1.1);
        }

        .source-tag {
            position: absolute;
            top: 6px;
            left: 6px;
            background: rgba(0, 0, 0, 0.85);
            color: white;
            font-size: 0.65rem;
            padding: 2px 6px;
            border-radius: 3px;
            font-weight: 600;
        }

        .card-info {
            padding: 0.75rem;
            flex-grow: 1;
            display: flex;
            flex-direction: column;
        }

        .card-title {
            font-size: 0.8rem;
            font-weight: 500;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            margin-bottom: 0.6rem;
            color: var(--text-muted);
            flex-grow: 1;
        }

        .btn-dl {
            background: var(--accent);
            color: white;
            text-decoration: none;
            font-size: 0.8rem;
            font-weight: 600;
            padding: 0.55rem 0.75rem;
            border-radius: 5px;
            text-align: center;
            transition: all 0.2s;
            border: none;
            cursor: pointer;
            font-family: inherit;
        }

        .btn-dl:hover {
            background: var(--accent-dark);
            transform: translateY(-1px);
        }

        .btn-dl:active {
            transform: translateY(0);
        }

        .pagination {
            display: flex;
            justify-content: center;
            align-items: center;
            gap: 0.4rem;
            margin-top: 2rem;
            margin-bottom: 1.5rem;
            flex-wrap: wrap;
        }

        .pagination a,
        .pagination span {
            padding: 0.5rem 0.75rem;
            border-radius: 5px;
            border: 1px solid var(--border);
            text-decoration: none;
            color: var(--text);
            font-weight: 500;
            font-size: 0.85rem;
            transition: all 0.2s;
            cursor: pointer;
        }

        .pagination a:hover {
            background: var(--accent);
            color: white;
            border-color: var(--accent);
            transform: translateY(-1px);
        }

        .pagination .active {
            background: var(--accent);
            color: white;
            border-color: var(--accent);
        }

        .pagination .disabled {
            opacity: 0.5;
            cursor: not-allowed;
        }

        .empty-state {
            text-align: center;
            padding: 3rem 1rem;
            color: var(--text-muted);
        }

        .empty-state h1 {
            font-size: 1.5rem;
            margin-bottom: 0.6rem;
            color: var(--primary);
        }

        .empty-state p {
            font-size: 0.95rem;
        }

        .no-results {
            text-align: center;
            padding: 2.5rem 1rem;
        }

        .no-results h2 {
            font-size: 1.2rem;
            margin-bottom: 0.4rem;
            color: var(--primary);
        }

        .no-results p {
            color: var(--text-muted);
            font-size: 0.9rem;
        }

        footer {
            text-align: center;
            padding: 1.5rem 1rem;
            font-size: 0.8rem;
            color: var(--text-muted);
            border-top: 1px solid var(--border);
            margin-top: auto;
            background: var(--card-bg);
        }

        .footer-content {
            display: flex;
            justify-content: center;
            align-items: center;
            gap: 1rem;
            flex-wrap: wrap;
            margin-bottom: 0.75rem;
        }

        .footer-links {
            display: flex;
            gap: 1rem;
            justify-content: center;
            flex-wrap: wrap;
        }

        footer a {
            color: var(--accent);
            text-decoration: none;
            transition: color 0.2s;
            font-weight: 500;
        }

        footer a:hover {
            color: var(--accent-dark);
        }

        .whatsapp-link {
            display: inline-flex;
            align-items: center;
            gap: 0.4rem;
            color: #25d366;
            text-decoration: none;
            font-weight: 600;
            transition: all 0.2s;
            padding: 0.4rem 0.8rem;
            border: 1.5px solid #25d366;
            border-radius: 5px;
            font-size: 0.8rem;
        }

        .whatsapp-link:hover {
            background: #25d366;
            color: white;
            transform: translateY(-1px);
        }

        .whatsapp-link svg {
            width: 16px;
            height: 16px;
        }

        @media (max-width: 768px) {
            header {
                padding: 0.6rem 0.75rem;
            }

            .logo {
                font-size: 1rem;
            }

            .logo svg {
                width: 20px;
                height: 20px;
            }

            .main-container {
                padding: 1rem;
            }

            .grid {
                grid-template-columns: repeat(auto-fill, minmax(140px, 1fr));
                gap: 0.8rem;
            }

            .search-form input,
            .search-form button {
                padding: 0.55rem 0.8rem;
                font-size: 0.9rem;
            }

            .empty-state {
                padding: 2rem 1rem;
            }

            .empty-state h1 {
                font-size: 1.3rem;
            }
        }

        @media (max-width: 480px) {
            .grid {
                grid-template-columns: repeat(auto-fill, minmax(110px, 1fr));
                gap: 0.6rem;
            }

            .stats {
                font-size: 0.7rem;
                padding: 0.3rem 0.6rem;
            }

            .pagination a,
            .pagination span {
                padding: 0.4rem 0.6rem;
                font-size: 0.75rem;
            }

            .whatsapp-link {
                padding: 0.35rem 0.6rem;
                font-size: 0.75rem;
            }

            .whatsapp-link svg {
                width: 14px;
                height: 14px;
            }
        }

        img {
            will-change: transform;
        }

        .card {
            will-change: transform;
        }

        ::-webkit-scrollbar {
            width: 6px;
        }

        ::-webkit-scrollbar-track {
            background: var(--bg);
        }

        ::-webkit-scrollbar-thumb {
            background: var(--border);
            border-radius: 3px;
        }

        ::-webkit-scrollbar-thumb:hover {
            background: var(--text-muted);
        }
    </style>
</head>
<body>
    <header>
        <a href="index.php" class="logo">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round">
                <rect width="18" height="18" x="3" y="3" rx="2" ry="2"/>
                <circle cx="9" cy="9" r="2"/>
                <path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/>
            </svg>
            ImagePro
        </a>
        <div class="stats">
            👥 <?= number_format($visitors) ?> views
        </div>
    </header>

    <main class="main-container">
        <div class="search-box">
            <form class="search-form" method="GET" action="index.php">
                <input 
                    type="text" 
                    name="q" 
                    placeholder="Search images..." 
                    value="<?= htmlspecialchars($query) ?>" 
                    autocomplete="off"
                    required
                >
                <button type="submit">Search</button>
            </form>
        </div>

        <?php if ($query): ?>
            <?php if ($images): ?>
                <div class="grid">
                    <?php foreach ($images as $img): ?>
                        <div class="card">
                            <div class="img-container">
                                <img 
                                    src="<?= htmlspecialchars($img['thumb']) ?>" 
                                    alt="<?= htmlspecialchars($img['title']) ?>" 
                                    loading="lazy" 
                                    onerror="this.parentElement.style.display='none'"
                                >
                                <span class="source-tag">Bing</span>
                            </div>
                            <div class="card-info">
                                <div class="card-title" title="<?= htmlspecialchars($img['title']) ?>">
                                    <?= htmlspecialchars($img['title']) ?>
                                </div>
                                <a href="?download=<?= base64_encode($img['full']) ?>" class="btn-dl" download>Download</a>
                            </div>
                        </div>
                    <?php endforeach; ?>
                </div>

                <!-- Pagination -->
                <?php if ($total_images > $images_per_page): ?>
                    <div class="pagination">
                        <?php
                        $total_pages = ceil($total_images / $images_per_page);
                        $current_page = $page;
                        
                        // Previous button
                        if ($current_page > 1) {
                            echo '<a href="?q=' . urlencode($query) . '&page=' . ($current_page - 1) . '">← Prev</a>';
                        } else {
                            echo '<span class="disabled">← Prev</span>';
                        }
                        
                        // Page numbers
                        $start_page = max(1, $current_page - 2);
                        $end_page = min($total_pages, $current_page + 2);
                        
                        if ($start_page > 1) {
                            echo '<a href="?q=' . urlencode($query) . '&page=1">1</a>';
                            if ($start_page > 2) echo '<span>...</span>';
                        }
                        
                        for ($i = $start_page; $i <= $end_page; $i++) {
                            if ($i == $current_page) {
                                echo '<span class="active">' . $i . '</span>';
                            } else {
                                echo '<a href="?q=' . urlencode($query) . '&page=' . $i . '">' . $i . '</a>';
                            }
                        }
                        
                        if ($end_page < $total_pages) {
                            if ($end_page < $total_pages - 1) echo '<span>...</span>';
                            echo '<a href="?q=' . urlencode($query) . '&page=' . $total_pages . '">' . $total_pages . '</a>';
                        }
                        
                        // Next button
                        if ($current_page < $total_pages) {
                            echo '<a href="?q=' . urlencode($query) . '&page=' . ($current_page + 1) . '">Next →</a>';
                        } else {
                            echo '<span class="disabled">Next →</span>';
                        }
                        ?>
                    </div>
                <?php endif; ?>
            <?php else: ?>
                <div class="no-results">
                    <h2>No images found</h2>
                    <p>Try different keywords</p>
                </div>
            <?php endif; ?>
        <?php else: ?>
            <div class="empty-state">
                <h1>🎨 ImagePro</h1>
                <p>Fast & professional image downloader powered by Bing</p>
            </div>
        <?php endif; ?>
    </main>

    <footer>
        <div class="footer-content">
            <p>&copy; <?= date('Y') ?> ImagePro</p>
            <span>|</span>
            <p>Powered by Bing Images</p>
        </div>
        <div class="footer-links">
            <a href="https://whatsapp.com/channel/0029VavHzv259PwTIz1XxJ09" target="_blank" rel="noopener noreferrer" class="whatsapp-link" title="Join our WhatsApp Channel">
                <svg viewBox="0 0 24 24" fill="currentColor">
                    <path d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.67-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.076 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421-7.403h-.004a9.87 9.87 0 00-4.255.949c-1.238.503-2.335 1.236-3.356 2.257-1.02 1.02-1.754 2.117-2.257 3.355-.604 1.58-.949 3.3-.949 4.255 0 3.798 3.097 6.895 6.895 6.895 1.21 0 2.468-.276 3.679-.823 1.21-.546 2.313-1.281 3.356-2.257 1.02-1.02 1.754-2.117 2.257-3.356.604-1.579.949-3.299.949-4.254 0-3.798-3.097-6.895-6.895-6.895zm0-2.383C12.926 4.596 22 13.67 22 12c0 5.523-4.477 10-10 10S2 17.523 2 12 6.477 2 12 2z"/>
                </svg>
                WhatsApp
            </a>
        </div>
    </footer>

    <script>
        document.addEventListener('DOMContentLoaded', function() {
            // Increment visitor count on page load (non-blocking)
            if (!new URLSearchParams(window.location.search).has('download')) {
                fetch('total_user.php?action=increment', { method: 'GET', mode: 'no-cors' }).catch(() => {});
            }

            // Smooth scroll for pagination
            document.querySelectorAll('.pagination a').forEach(link => {
                link.addEventListener('click', function() {
                    window.scrollTo({ top: 0, behavior: 'smooth' });
                });
            });

            // Lazy load images
            const imageObserver = new IntersectionObserver((entries, observer) => {
                entries.forEach(entry => {
                    if (entry.isIntersecting) {
                        const img = entry.target;
                        img.style.opacity = '1';
                        observer.unobserve(img);
                    }
                });
            });

            document.querySelectorAll('img').forEach(img => {
                img.style.opacity = '0';
                img.style.transition = 'opacity 0.3s ease-in';
                imageObserver.observe(img);
            });
        });
    </script>
</body>
</html>
