(function () {
    'use strict';

    var App = window.App;

    function infoItem(label, value) {
        return '<div class="detail-item"><label>' + App.esc(label) + '</label><span>' + value + '</span></div>';
    }

    function passwordField(label, name, id, autocomplete, hint) {
        return '<div class="field full"><label>' + App.esc(label) + ' <span style="color:#d84654">*</span></label>' +
            '<div class="password-wrap"><input class="input" type="password" id="' + id + '" name="' + name + '" autocomplete="' + autocomplete + '" minlength="6" required>' +
            '<button type="button" class="pwd-toggle" data-toggle-password="' + id + '">显示</button></div>' +
            (hint ? '<div class="form-hint">' + App.esc(hint) + '</div>' : '') + '</div>';
    }

    function strengthOf(value) {
        if (!value) {
            return { key: '', text: '请输入新密码' };
        }
        var score = 0;
        if (value.length >= 6) {
            score++;
        }
        if (value.length >= 10) {
            score++;
        }
        if (/[A-Za-z]/.test(value) && /\d/.test(value)) {
            score++;
        }
        if (/[^A-Za-z0-9]/.test(value)) {
            score++;
        }
        if (score <= 1) {
            return { key: 'weak', text: '密码强度：弱' };
        }
        if (score <= 2) {
            return { key: 'medium', text: '密码强度：中' };
        }
        return { key: 'strong', text: '密码强度：强' };
    }

    App.pages.account = {
        title: '账号安全',
        crumb: '综合应用 / 账号安全',
        render: function (view, user) {
            view.innerHTML =
                '<div class="page-head"><div><h3>账号安全</h3><p>查看当前登录账号信息，并定期修改登录密码，保障账号安全。</p></div></div>' +
                '<div class="account-grid">' +
                '<div class="card"><div class="card-head"><h4>账号信息</h4><span class="card-sub">当前登录身份</span></div>' +
                '<div class="card-pad" style="padding-top:0"><div class="detail-grid">' +
                infoItem('登录账号', '<span class="mono">' + App.esc(user.username || '—') + '</span>') +
                infoItem('姓名 / 昵称', App.esc(user.displayName || '—')) +
                infoItem('角色权限', App.roleBadge(user.role)) +
                infoItem('账号状态', App.esc(user.status || '启用')) +
                (user.taxpayerName ? infoItem('绑定纳税人', App.esc(user.taxpayerName)) : '') +
                infoItem('创建时间', App.esc(App.dateTime(user.createdAt))) +
                '</div></div></div>' +
                '<div class="card"><div class="card-head"><h4>修改登录密码</h4><span class="card-sub">新密码至少 6 位</span></div>' +
                '<div class="card-pad" style="padding-top:0">' +
                '<form id="account-password-form" class="form-grid account-form">' +
                passwordField('原密码', 'oldPassword', 'account-old-password', 'current-password', '') +
                passwordField('新密码', 'newPassword', 'account-new-password', 'new-password', '建议混合字母、数字与符号，长度不少于 6 位') +
                '<div class="field full"><div class="password-strength" id="password-strength"><span class="strength-track"><i id="password-strength-fill"></i></span><em id="password-strength-text">请输入新密码</em></div></div>' +
                passwordField('确认新密码', 'confirmPassword', 'account-confirm-password', 'new-password', '') +
                '<div class="field full"><div class="form-tip"><strong>提示：</strong>修改成功后请使用新密码继续登录；为保障安全，请勿将密码告知他人。</div></div>' +
                '<div class="field full account-actions"><button type="submit" class="btn primary" id="account-save">' + App.icon('key', 15) + '保存新密码</button><button type="button" class="btn ghost" id="account-reset">清空重填</button></div>' +
                '</form></div></div></div>';

            var form = view.querySelector('#account-password-form');
            var newPassword = view.querySelector('#account-new-password');
            var strengthBox = view.querySelector('#password-strength');
            var strengthText = view.querySelector('#password-strength-text');
            var strengthFill = view.querySelector('#password-strength-fill');

            function updateStrength() {
                var info = strengthOf(newPassword.value);
                strengthBox.className = 'password-strength' + (info.key ? ' ' + info.key : '');
                strengthText.textContent = info.text;
                strengthFill.style.width = info.key === 'weak' ? '33%' : (info.key === 'medium' ? '66%' : (info.key === 'strong' ? '100%' : '0%'));
            }

            view.querySelectorAll('[data-toggle-password]').forEach(function (button) {
                button.addEventListener('click', function () {
                    var input = view.querySelector('#' + button.getAttribute('data-toggle-password'));
                    var show = input.type === 'password';
                    input.type = show ? 'text' : 'password';
                    button.textContent = show ? '隐藏' : '显示';
                });
            });

            newPassword.addEventListener('input', updateStrength);

            view.querySelector('#account-reset').addEventListener('click', function () {
                form.reset();
                view.querySelectorAll('.pwd-toggle').forEach(function (button) {
                    button.textContent = '显示';
                    var input = view.querySelector('#' + button.getAttribute('data-toggle-password'));
                    if (input) {
                        input.type = 'password';
                    }
                });
                updateStrength();
            });

            form.addEventListener('submit', function (event) {
                event.preventDefault();
                if (!form.reportValidity()) {
                    return;
                }
                var data = App.readForm(form);
                var oldPassword = (data.oldPassword || '').trim();
                var newValue = (data.newPassword || '').trim();
                var confirmPassword = (data.confirmPassword || '').trim();
                if (newValue !== confirmPassword) {
                    App.toast('两次输入的新密码不一致', 'error');
                    return;
                }
                if (newValue === oldPassword) {
                    App.toast('新密码不能与原密码相同', 'error');
                    return;
                }
                var button = view.querySelector('#account-save');
                App.setBusy(button, true, '保存中...');
                API.put('/auth/password', { oldPassword: oldPassword, newPassword: newValue }).then(function (result) {
                    App.setBusy(button, false);
                    form.reset();
                    view.querySelectorAll('.pwd-toggle').forEach(function (toggle) {
                        toggle.textContent = '显示';
                        var input = view.querySelector('#' + toggle.getAttribute('data-toggle-password'));
                        if (input) {
                            input.type = 'password';
                        }
                    });
                    updateStrength();
                    App.toast((result && result.message) || '密码修改成功');
                }).catch(function (error) {
                    App.setBusy(button, false);
                    App.toast(error.message, 'error');
                });
            });

            updateStrength();
        }
    };
})();
