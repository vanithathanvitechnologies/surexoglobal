<?php
/**
 * Website Subcategories API
 *
 * GET api/website/subcategories.php   (Optional ?category=... or ?categoryId=...)
 */

require_once dirname(__DIR__) . '/helpers/response.php';

setupApiHeaders();

if (getRequestMethod() !== 'GET') {
    jsonError('Method not allowed. Use GET.', 405);
}

try {
    $pdo = Database::getConnection();
    ensureSubcategorySchema($pdo);

    $countRows = $pdo->query("SELECT subcategory, COUNT(*) AS cnt FROM products WHERE subcategory <> '' GROUP BY subcategory")->fetchAll();
    $counts = [];
    foreach ($countRows as $cr) {
        $counts[$cr['subcategory']] = (int)$cr['cnt'];
    }

    $categoryId = trim((string)($_GET['categoryId'] ?? $_GET['category'] ?? ''));
    if ($categoryId !== '' && $categoryId !== 'all') {
        $stmt = $pdo->prepare(
            'SELECT s.*, c.name AS category_name
             FROM subcategories s
             LEFT JOIN categories c ON c.id = s.category_id
             WHERE s.category_id = ?
             ORDER BY s.sort_order ASC, s.name ASC'
        );
        $stmt->execute([$categoryId]);
        $rows = $stmt->fetchAll();
    } else {
        $rows = $pdo->query(
            'SELECT s.*, c.name AS category_name
             FROM subcategories s
             LEFT JOIN categories c ON c.id = s.category_id
             ORDER BY s.sort_order ASC, s.name ASC'
        )->fetchAll();
    }

    $subcategories = [];
    foreach ($rows as $r) {
        $liveCount = $counts[$r['id']] ?? 0;
        $subcategories[] = formatSubcategory($r, $liveCount, (string)($r['category_name'] ?? $r['category_id']));
    }

    jsonSuccess($subcategories, 'Subcategories fetched', 200, ['total' => count($subcategories)]);
} catch (Throwable $e) {
    jsonError('Failed to fetch subcategories: ' . (APP_DEBUG ? $e->getMessage() : 'Internal error'), 500);
}
