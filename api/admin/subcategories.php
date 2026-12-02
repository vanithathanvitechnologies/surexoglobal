<?php
/**
 * Admin Subcategories Master CRUD API
 *
 * GET    api/admin/subcategories.php            (Optional ?categoryId=...)
 * POST   api/admin/subcategories.php            (Create new subcategory)
 * PUT    api/admin/subcategories.php?id=...     (Update subcategory)
 * DELETE api/admin/subcategories.php?id=...     (Delete subcategory)
 */

require_once dirname(__DIR__) . '/helpers/auth.php';

setupApiHeaders();

$method = getRequestMethod();

try {
    $pdo = Database::getConnection();
    ensureSubcategorySchema($pdo);
    requireAdmin($pdo);

    if ($method === 'GET') {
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
    }

    if ($method === 'POST') {
        $input = getJsonInput();
        $name = trim((string)($input['name'] ?? ''));
        $categoryId = trim((string)($input['categoryId'] ?? ($input['category'] ?? '')));
        $image = trim((string)($input['image'] ?? ''));

        if ($name === '') {
            jsonError('Subcategory name is required.', 422);
        }
        if ($categoryId === '' || $categoryId === 'all') {
            jsonError('Valid parent category is required.', 422);
        }
        if ($image === '') {
            jsonError('Subcategory image URL is required.', 422);
        }

        $catStmt = $pdo->prepare('SELECT id, name FROM categories WHERE id = ? LIMIT 1');
        $catStmt->execute([$categoryId]);
        $parentCat = $catStmt->fetch();
        if (!$parentCat) {
            jsonError('Parent category not found.', 404);
        }

        $id = !empty($input['id']) ? slugify((string)$input['id']) : slugify($name);
        $description = trim((string)($input['description'] ?? ''));
        $sortOrder = isset($input['sortOrder']) && $input['sortOrder'] !== ''
            ? (int)$input['sortOrder']
            : ((int)$pdo->query('SELECT COALESCE(MAX(sort_order), 0) FROM subcategories')->fetchColumn() + 1);

        $chk = $pdo->prepare('SELECT id FROM subcategories WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        if ($chk->fetch()) {
            jsonError("Subcategory with slug \"{$id}\" already exists.", 409);
        }

        $ins = $pdo->prepare(
            'INSERT INTO subcategories (id, category_id, name, image, description, count, sort_order) VALUES (?, ?, ?, ?, ?, 0, ?)'
        );
        $ins->execute([$id, $categoryId, $name, $image, $description, $sortOrder]);

        $stmt = $pdo->prepare(
            'SELECT s.*, c.name AS category_name
             FROM subcategories s
             LEFT JOIN categories c ON c.id = s.category_id
             WHERE s.id = ? LIMIT 1'
        );
        $stmt->execute([$id]);
        $created = formatSubcategory($stmt->fetch(), 0, (string)$parentCat['name']);

        jsonSuccess($created, "Subcategory \"{$created['name']}\" added successfully!", 201);
    }

    if ($method === 'PUT') {
        $input = getJsonInput();
        $id = trim((string)($_GET['id'] ?? ($input['id'] ?? '')));
        if ($id === '') {
            jsonError('Subcategory ID is required.', 422);
        }

        $stmt = $pdo->prepare('SELECT * FROM subcategories WHERE id = ? LIMIT 1');
        $stmt->execute([$id]);
        $existing = $stmt->fetch();
        if (!$existing) {
            jsonError('Subcategory not found.', 404);
        }

        $name = isset($input['name']) ? trim((string)$input['name']) : (string)$existing['name'];
        if ($name === '') {
            jsonError('Subcategory name is required.', 422);
        }

        $categoryId = isset($input['categoryId'])
            ? trim((string)$input['categoryId'])
            : (isset($input['category']) ? trim((string)$input['category']) : (string)$existing['category_id']);

        if ($categoryId === '' || $categoryId === 'all') {
            jsonError('Valid parent category is required.', 422);
        }

        $catStmt = $pdo->prepare('SELECT id, name FROM categories WHERE id = ? LIMIT 1');
        $catStmt->execute([$categoryId]);
        $parentCat = $catStmt->fetch();
        if (!$parentCat) {
            jsonError('Parent category not found.', 404);
        }

        $image = isset($input['image']) ? trim((string)$input['image']) : (string)$existing['image'];
        if ($image === '') {
            jsonError('Subcategory image URL is required.', 422);
        }
        $description = isset($input['description']) ? trim((string)$input['description']) : (string)$existing['description'];
        $sortOrder = isset($input['sortOrder']) && $input['sortOrder'] !== ''
            ? (int)$input['sortOrder']
            : (int)$existing['sort_order'];

        $upd = $pdo->prepare(
            'UPDATE subcategories SET category_id = ?, name = ?, image = ?, description = ?, sort_order = ? WHERE id = ?'
        );
        $upd->execute([$categoryId, $name, $image, $description, $sortOrder, $id]);

        // Synchronize product category/subcategory metadata when subcategory is renamed or moved
        if ($name !== (string)$existing['name'] || $categoryId !== (string)$existing['category_id']) {
            $sync = $pdo->prepare('UPDATE products SET category = ?, category_name = ?, subcategory_name = ? WHERE subcategory = ?');
            $sync->execute([$categoryId, (string)$parentCat['name'], $name, $id]);
        }

        $fetch = $pdo->prepare(
            'SELECT s.*, c.name AS category_name
             FROM subcategories s
             LEFT JOIN categories c ON c.id = s.category_id
             WHERE s.id = ? LIMIT 1'
        );
        $fetch->execute([$id]);

        $cntStmt = $pdo->prepare('SELECT COUNT(*) FROM products WHERE subcategory = ?');
        $cntStmt->execute([$id]);
        $liveCount = (int)$cntStmt->fetchColumn();

        jsonSuccess(formatSubcategory($fetch->fetch(), $liveCount, (string)$parentCat['name']), 'Subcategory updated successfully!');
    }

    if ($method === 'DELETE') {
        $input = getJsonInput();
        $id = trim((string)($_GET['id'] ?? ($input['id'] ?? '')));
        if ($id === '') {
            jsonError('Subcategory ID is required.', 422);
        }

        $del = $pdo->prepare('DELETE FROM subcategories WHERE id = ?');
        $del->execute([$id]);
        if ($del->rowCount() === 0) {
            jsonError('Subcategory not found.', 404);
        }

        // Detach deleted subcategory from products while preserving parent category
        $clr = $pdo->prepare("UPDATE products SET subcategory = '', subcategory_name = '' WHERE subcategory = ?");
        $clr->execute([$id]);

        jsonSuccess(['id' => $id], 'Subcategory deleted successfully.');
    }

    jsonError('Method not allowed.', 405);
} catch (Throwable $e) {
    jsonError('Admin subcategories error: ' . (APP_DEBUG ? $e->getMessage() : 'Internal error'), 500);
}
