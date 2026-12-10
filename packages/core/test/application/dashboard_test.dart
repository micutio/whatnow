import 'package:test/test.dart';
import 'package:whatnow_core/whatnow_core.dart';

void main() {
  // Dashboard lifecycle tests

  const PriorityMetric priorityMetric = ImportanceOnly();
  Dashboard createDashboard({List<ValidatedTask>? tasks}) => Dashboard(
    priority: priorityMetric,
    topicRepo: CoreTopicRepository(),
    taskRepo: CoreTaskRepository(items: tasks),
  );

  group('RQ-DB-1: A new task must belong to a topic, or unnamed', () {
    test('An empty dashboard contains only the unnamed topic', () {
      final dashboard = createDashboard();
      final allTopics = dashboard.allTopics;
      expect(allTopics.length, equals(1));
    });

    test('The unnamed topic should be available through its ID.', () {
      final dashboard = createDashboard();
      final unnamedTopic = dashboard.tryGetTopicById(Topic.defaultId);
      expect(unnamedTopic, isNotNull);

      final invalidTopic = dashboard.tryGetTopicById('invalid Id');
      expect(invalidTopic, isNull);
    });

    test('A new topic should be able to be found after creating it.', () {
      final dashboard = createDashboard()
        ..createNewTopic(title: 'newTopic', description: 'none');
      final allTopics = dashboard.allTopics;
      expect(allTopics.length, equals(2));

      final newTopic = dashboard.tryGetTopicByTitle('newTopic');
      expect(newTopic, isNotNull);

      final invalidTopic = dashboard.tryGetTopicByTitle('invalidTopic');
      expect(invalidTopic, isNull);
    });

    test('A new valid task can be created from/for the unnamed topic.', () {
      final dashboard = createDashboard()
        ..createTask(
          topicId: Topic.defaultId,
          title: 'New Valid Task',
          importance: 50,
        );
      final unnamedTopicTasks = dashboard.getForTopic(Topic.defaultId);
      expect(unnamedTopicTasks.length, equals(1));
    });

    test('A new task cannot be created from an invalid topic', () {
      final dashboard = createDashboard();
      expect(
        () => dashboard.createTask(
          topicId: 'invalid title',
          title: 'New Task',
          importance: 50,
        ),
        throwsArgumentError,
      );
    });
  });

  group('RQ-DB-2: Closing a task', () {
    test('Closing a task should close it and keep it closed', () {
      final dashboard = createDashboard()
        ..createTask(
          topicId: Topic.defaultId,
          title: 'HighPrioTask',
          importance: 90,
        );
      final task = dashboard.getPrioritizedForTopic(Topic.defaultId).first;
      expect(task.title, equals('HighPrioTask'));
      expect(task.importance, equals(90));
      expect(task.isClosed, isNot(equals(true)));

      dashboard.closeTask(task.id, task.topicId);
      final closedTask = dashboard.getClosedForTopic(Topic.defaultId).first;
      expect(closedTask.title, equals('HighPrioTask'));
      expect(closedTask.importance, equals(90));
      expect(closedTask.isClosed, equals(true));

      dashboard.closeTask(closedTask.id, closedTask.topicId);
      final closedAgainTask = dashboard
          .getClosedForTopic(Topic.defaultId)
          .first;
      expect(closedAgainTask.title, equals('HighPrioTask'));
      expect(closedAgainTask.importance, equals(90));
      expect(closedAgainTask.isClosed, equals(true));
    });

    test('Closing a task should close it and only reopen should reopen it', () {
      final dashboard = createDashboard()
        ..createTask(
          topicId: Topic.defaultId,
          title: 'HighPrioTask2',
          importance: 95,
        );
      final task = dashboard.getPrioritizedForTopic(Topic.defaultId).first;
      expect(task.title, equals('HighPrioTask2'));
      expect(task.importance, equals(95));
      expect(task.isClosed, isNot(equals(true)));

      dashboard.closeTask(task.id, task.topicId);
      final closedTask = dashboard.getClosedForTopic(Topic.defaultId).first;
      expect(closedTask.title, equals('HighPrioTask2'));
      expect(closedTask.importance, equals(95));
      expect(closedTask.isClosed, equals(true));

      dashboard.closeTask(closedTask.id, closedTask.topicId);
      final reopenedTask = dashboard.getClosedForTopic(Topic.defaultId).first;
      expect(reopenedTask.title, equals('HighPrioTask2'));
      expect(reopenedTask.importance, equals(95));
      expect(reopenedTask.isClosed, equals(true));
    });

    test('Closing a task should update the updatedAt field', () {
      final pastTask = Task(
        topicId: Topic.defaultId,
        title: 'HighPrioTask3',
        importance: 98,
        now: DateTime.utc(2020),
      ).validate();
      final dashboard = createDashboard(tasks: [pastTask]);

      final task = dashboard.getPrioritizedForTopic(Topic.defaultId).first;
      expect(task.title, equals('HighPrioTask3'));
      expect(task.importance, equals(98));
      expect(task.updatedAt, equals(task.createdAt));

      dashboard.closeTask(task.id, task.topicId);
      final closedTask = dashboard.getClosedForTopic(Topic.defaultId).first;
      expect(closedTask.title, equals('HighPrioTask3'));
      expect(closedTask.importance, equals(98));
      expect(closedTask.updatedAt, isNot(equals(closedTask.createdAt)));
    });
  });
}
