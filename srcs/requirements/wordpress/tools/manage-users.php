<?php

$admin_user = getenv('WORDPRESS_ADMIN_USER');
$admin_email = getenv('WORDPRESS_ADMIN_EMAIL');
$regular_user = getenv('WORDPRESS_USER');
$regular_email = getenv('WORDPRESS_USER_EMAIL');

$admin_password = trim(file_get_contents('/run/secrets/wp_admin_password'));
$regular_password = trim(file_get_contents('/run/secrets/wp_user_password'));

if (!$admin_password || !$regular_password) {
    fwrite(STDERR, "ERROR: A WordPress password secret is empty.\n");
    exit(1);
}

// Disable password and email change notifications.
add_filter('send_password_change_email', '__return_false');
add_filter('send_email_change_email', '__return_false');

function ensure_user($username, $email, $password, $role)
{
    $existing_user = get_user_by('login', $username);

    $user_data = array(
        'user_login' => $username,
        'user_email' => $email,
        'user_pass' => $password,
        'role' => $role,
        'display_name' => $username
    );

    if ($existing_user) {
        $user_data['ID'] = $existing_user->ID;
        $result = wp_update_user($user_data);
        $action = 'Updated';
    } else {
        $result = wp_insert_user($user_data);
        $action = 'Created';
    }

    if (is_wp_error($result)) {
        fwrite(
            STDERR,
            "ERROR: Could not process user {$username}: "
            . $result->get_error_message() . "\n"
        );
        exit(1);
    }

    echo "Success: {$action} user {$username} ({$role}).\n";
}

ensure_user(
    $admin_user,
    $admin_email,
    $admin_password,
    'administrator'
);

ensure_user(
    $regular_user,
    $regular_email,
    $regular_password,
    'subscriber'
);

unset($admin_password, $regular_password);