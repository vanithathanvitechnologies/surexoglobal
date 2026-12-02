<?php
/**
 * Website Categories API
 *
 * GET api/website/categories.php
 */

require_once dirname(__DIR__) . '/helpers/response.php';

setupApiHeaders();

if (getRequestMethod() !== 'GET') {
    jsonError('Method not allowed. Use GET.', 405);
}

try {
    $pdo = Database::getConnection();
    ensureSubcategorySchema($pdo);

    $countRows = $pdo->query('SELECT category, COUNT(*) AS cnt FROM products GROUP BY category')->fetchAll();
    $counts = [];
    $totalProducts = 0;
    foreach ($countRows as $cr) {
        $counts[$cr['category']] = (int)$cr['cnt'];
        $totalProducts += (int)$cr['cnt'];
    }

    $subCountRows = $pdo->query("SELECT subcategory, COUNT(*) AS cnt FROM products WHERE subcategory <> '' GROUP BY subcategory")->fetchAll();
    $subCounts = [];
    foreach ($subCountRows as $scr) {
        $subCounts[$scr['subcategory']] = (int)$scr['cnt'];
    }

    $catRows = $pdo->query('SELECT * FROM categories ORDER BY sort_order ASC, name ASC')->fetchAll();
    $catNames = [];
    foreach ($catRows as $crow) {
        $catNames[$crow['id']] = (string)$crow['name'];
    }

    $subsByCat = [];
    foreach ($pdo->query('SELECT * FROM subcategories ORDER BY sort_order ASC, name ASC')->fetchAll() as $srow) {
        $cid = (string)$srow['category_id'];
        $subsByCat[$cid][] = formatSubcategory($srow, $subCounts[$srow['id']] ?? 0, $catNames[$cid] ?? $cid);
    }

    $categories = [];
    foreach ($catRows as $row) {
        $liveCount = ($row['id'] === 'all') ? $totalProducts : ($counts[$row['id']] ?? (int)$row['count']);
        $categories[] = formatCategory($row, $liveCount, $subsByCat[$row['id']] ?? []);
    }

    jsonSuccess($categories, 'Categories fetched', 200, ['total' => count($categories)]);
} catch (Throwable $e) {
    jsonError('Failed to fetch categories: ' . (APP_DEBUG ? $e->getMessage() : 'Internal error'), 500);
}
